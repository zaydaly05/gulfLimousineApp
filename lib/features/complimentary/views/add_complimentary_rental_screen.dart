import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/dark_form_fields.dart';
import '../../bookings/widgets/car_dates_fields.dart';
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
                  style: const TextStyle(color: Colors.white70),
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
                DarkDropdownField(
                  value: _vm.reason,
                  options: {
                    for (final reason in GrantGiftViewModel.reasons)
                      reason: giftReasonLabel(reason),
                  },
                  decoration: darkInputDecoration(tr('reason')),
                  onChanged: (reason) => _vm.reason = reason,
                ),
                const SizedBox(height: 12),
                CarPickerField(
                  form: _vm,
                  emptyMessage: tr('noCarsInTheFleet'),
                  noteFor: (car) =>
                      car.data['available'] == false ? tr('currentlyOut') : '',
                ),
                const SizedBox(height: 16),
                Text(
                  tr('howLong'),
                  style: const TextStyle(color: Colors.white70),
                ),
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
                RentalDateFields(form: _vm, pickupLabel: tr('selectStartDate')),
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
                DarkSubmitButton(
                  label: tr('grantCar'),
                  labelColor: Colors.white,
                  busy: _vm.isBusy,
                  onPressed: _save,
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
}
