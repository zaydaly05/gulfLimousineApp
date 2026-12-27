import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/dark_form_fields.dart';
import '../view_models/new_booking_view_model.dart';
import '../widgets/car_dates_fields.dart';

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
                CarPickerField(
                  form: _vm,
                  emptyMessage: tr('noCarsAvailableAddA'),
                ),
                const SizedBox(height: 16),
                DarkDropdownField(
                  value: _vm.status,
                  options: {
                    for (final status in NewBookingViewModel.statuses)
                      status: statusLabel(status),
                  },
                  decoration: darkInputDecoration(tr('status')),
                  onChanged: (status) => _vm.status = status,
                ),
                const SizedBox(height: 16),
                RentalDateFields(
                  form: _vm,
                  pickupLabel: tr('selectPickupDate'),
                ),
                RentalTotalText(
                  days: _vm.days,
                  pricePerDay: _vm.pricePerDay,
                  total: _vm.total,
                ),
                const SizedBox(height: 24),
                DarkSubmitButton(
                  label: tr('confirmBooking'),
                  labelColor: Colors.white,
                  busy: _vm.isBusy,
                  onPressed: _createBooking,
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
