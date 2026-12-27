import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/dark_form_fields.dart';
import '../view_models/grant_gift_view_model.dart';

class AddComplimentaryRentalScreen extends StatefulWidget {
  const AddComplimentaryRentalScreen({super.key});

  @override
  State<AddComplimentaryRentalScreen> createState() =>
      _AddComplimentaryRentalScreenState();
}

class _AddComplimentaryRentalScreenState
    extends State<AddComplimentaryRentalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _vm = GrantGiftViewModel();
  final name = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final notes = TextEditingController();

  @override
  void dispose() {
    _vm.dispose();
    name.dispose();
    phone.dispose();
    email.dispose();
    notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart
        ? (_vm.pickupDate ?? DateTime.now())
        : (_vm.returnDate ?? _vm.pickupDate ?? DateTime.now());

    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime(2035),
      initialDate: initial.isBefore(DateTime.now()) ? DateTime.now() : initial,
    );
    if (picked == null) return;

    if (isStart) {
      _vm.pickupDate = picked;
    } else {
      _vm.returnDate = picked;
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    if (_vm.problem() case final problem?) {
      messenger.showError(problem);
      return;
    }
    try {
      await _vm.grantGift(
        name: name.text,
        phone: phone.text,
        email: email.text,
        notes: notes.text,
      );
      if (!mounted) return;
      Navigator.pop(context);
      messenger.showSuccess(tr('carGrantedItIsHidden'));
    } catch (e) {
      messenger.showError(e);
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
          title: Text(tr('grantComplimentaryCar2')),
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
                Text(
                  tr('useThisWhenTheOwner'),
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 16),
                DarkTextFormField(name, tr('recipientName')),
                DarkTextFormField(
                  phone,
                  tr('phone'),
                  type: TextInputType.phone,
                  required: false,
                ),
                DarkTextFormField(
                  email,
                  tr('email'),
                  type: TextInputType.emailAddress,
                  required: false,
                ),
                DropdownButtonFormField<String>(
                  initialValue: _vm.reason,
                  dropdownColor: Colors.grey.shade900,
                  style: const TextStyle(color: Colors.white),
                  decoration: darkInputDecoration(tr('reason')),
                  items: GrantGiftViewModel.reasons
                      .map(
                        (r) => DropdownMenuItem(
                          value: r,
                          child: Text(giftReasonLabel(r)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) _vm.reason = v;
                  },
                ),
                const SizedBox(height: 12),
                Builder(
                  builder: (context) {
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
                          tr('noCarsInTheFleet'),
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
                        final available = car.data['available'] != false;
                        final price = (car.pricePerDay ?? 0).toStringAsFixed(0);
                        return DropdownMenuItem(
                          value: car.id,
                          child: Text(
                            '${car.brand} ${car.name} · ${tr('egpPerDay', args: {'amount': price})}${available ? '' : ' ${tr('currentlyOut')}'}'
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
                Text(tr('howLong'), style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _chip(tr('oneDay'), 1),
                    _chip(tr('threeDays'), 3),
                    _chip(tr('oneWeek'), 7),
                    _chip(tr('twoWeeks'), 14),
                    _chip(tr('oneMonth'), 30),
                  ],
                ),
                const SizedBox(height: 12),
                _dateButton(
                  tr('selectStartDate'),
                  _vm.pickupDate,
                  () => _pickDate(isStart: true),
                ),
                _dateButton(
                  tr('selectReturnDate'),
                  _vm.returnDate,
                  () => _pickDate(isStart: false),
                ),
                if (_vm.days > 0 && _vm.pricePerDay > 0)
                  Text(
                    tr(
                      'daySEgpEgpGifted',
                      args: {
                        '_days': '${_vm.days}',
                        'toStringAsFixed': _vm.pricePerDay.toStringAsFixed(0),
                        'toStringAsFixed2': _vm.total.toStringAsFixed(0),
                      },
                    ),
                    style: const TextStyle(
                      color: Colors.orange,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else if (_vm.days > 0)
                  Text(
                    tr('daySGiftValueWill', args: {'_days': '${_vm.days}'}),
                    style: const TextStyle(color: Colors.orange),
                  ),
                const SizedBox(height: 12),
                DarkTextFormField(notes, tr('internalNote'), required: false),
                const SizedBox(height: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    padding: const EdgeInsets.all(14),
                  ),
                  onPressed: _vm.isBusy ? null : _save,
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
                          tr('grantCar'),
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

  Widget _chip(String label, int days) {
    return ActionChip(
      label: Text(label),
      backgroundColor: Colors.grey.shade900,
      labelStyle: const TextStyle(color: Colors.white),
      side: const BorderSide(color: Colors.orange),
      onPressed: () => _vm.applyDuration(days),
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
