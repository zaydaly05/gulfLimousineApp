import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/dark_form_fields.dart';
import '../view_models/new_booking_view_model.dart';

class NewBookingScreen extends StatefulWidget {
  const NewBookingScreen({super.key});

  @override
  State<NewBookingScreen> createState() => _NewBookingScreenState();
}

class _NewBookingScreenState extends State<NewBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _vm = NewBookingViewModel();

  final name = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();

  @override
  void dispose() {
    _vm.dispose();
    name.dispose();
    email.dispose();
    phone.dispose();
    super.dispose();
  }

  Future<void> _createBooking() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final problem = _vm.problem();
    if (problem != null) {
      messenger.showError(problem);
      return;
    }
    try {
      await _vm.create(name: name.text, email: email.text, phone: phone.text);
      if (!mounted) return;
      Navigator.pop(context);
      messenger.showSuccess(tr('bookingCreatedSuccessfully'));
    } catch (e) {
      messenger.showError(e);
    }
  }

  Future<void> _pickDate({required bool isPickup}) async {
    final initial = isPickup
        ? (_vm.pickupDate ?? DateTime.now())
        : (_vm.returnDate ?? _vm.pickupDate ?? DateTime.now());

    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime(2035),
      initialDate: initial.isBefore(DateTime.now()) ? DateTime.now() : initial,
    );
    if (picked == null) return;

    if (isPickup) {
      _vm.pickupDate = picked;
    } else {
      _vm.returnDate = picked;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          title: Text(tr('newBooking')),
        ),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              24 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            // Not a lazy list: a field scrolled out of view must still be
            // validated on save.
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: cascadeIn([
                DarkTextFormField(name, tr('customerName')),
                DarkTextFormField(
                  email,
                  tr('email'),
                  type: TextInputType.emailAddress,
                  required: false,
                ),
                DarkTextFormField(
                  phone,
                  tr('phoneNumber'),
                  type: TextInputType.phone,
                  required: false,
                ),
                const SizedBox(height: 8),
                Builder(
                  builder: (context) {
                    if (_vm.error != null) {
                      // Inline: this sits inside the form's column.
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          friendlyError(_vm.error),
                          style: TextStyle(color: Colors.red.shade300),
                        ),
                      );
                    }
                    if (_vm.isLoading) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }

                    final cars = _vm.cars;
                    if (cars.isEmpty) {
                      return Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: Text(
                          tr('noCarsAvailableAddA'),
                          style: TextStyle(color: Colors.redAccent),
                        ),
                      );
                    }

                    return DropdownButtonFormField<String>(
                      initialValue: _vm.selectedCar?.id,
                      dropdownColor: Colors.grey.shade900,
                      style: const TextStyle(color: Colors.white),
                      decoration: darkInputDecoration(tr('carFallback')),
                      hint: Text(
                        tr('selectCar'),
                        style: TextStyle(color: Colors.white70),
                      ),
                      items: cars.map((car) {
                        final price = car.pricePerDay ?? 0;
                        return DropdownMenuItem(
                          value: car.id,
                          child: Text(
                            '${car.brand} ${car.name} · ${tr('egpPerDay', args: {'amount': price.toStringAsFixed(0)})}'
                                .trim(),
                          ),
                        );
                      }).toList(),
                      validator: (v) => v == null ? tr('required') : null,
                      onChanged: (id) {
                        if (id != null) _vm.selectCar(id);
                      },
                    );
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _vm.status,
                  dropdownColor: Colors.grey.shade900,
                  style: const TextStyle(color: Colors.white),
                  decoration: darkInputDecoration(tr('status')),
                  items: NewBookingViewModel.statuses
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(statusLabel(s)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) _vm.status = v;
                  },
                ),
                const SizedBox(height: 16),
                _dateButton(
                  tr('selectPickupDate'),
                  _vm.pickupDate,
                  () => _pickDate(isPickup: true),
                ),
                _dateButton(
                  tr('selectReturnDate'),
                  _vm.returnDate,
                  () => _pickDate(isPickup: false),
                ),
                if (_vm.days > 0 && _vm.pricePerDay > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    tr(
                      'daySEgpEgp',
                      args: {
                        '_days': '${_vm.days}',
                        'toStringAsFixed': _vm.pricePerDay.toStringAsFixed(0),
                        'toStringAsFixed2': _vm.total.toStringAsFixed(0),
                      },
                    ),
                    style: const TextStyle(color: Colors.orange),
                  ),
                ],
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    padding: const EdgeInsets.all(14),
                  ),
                  onPressed: _vm.isBusy ? null : _createBooking,
                  child: _vm.isBusy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black,
                          ),
                        )
                      : Text(
                          tr('confirmBooking'),
                          style: TextStyle(color: Colors.white),
                        ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dateButton(String label, DateTime? date, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: BorderSide(color: Colors.grey.shade700),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        ),
        onPressed: onTap,
        child: Row(
          children: [
            const Icon(Icons.calendar_today, size: 18, color: Colors.orange),
            const SizedBox(width: 10),
            Text(date == null ? label : DateFormat('dd MMM yyyy').format(date)),
          ],
        ),
      ),
    );
  }
}
