import 'package:flutter/material.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/widgets/dark_form_fields.dart';
import '../../fleet/models/car.dart';
import '../view_models/car_dates_form_view_model.dart';

// The parts shared by the admin forms that put a car on dates: a manual
// booking and a complimentary rental.

/// Picks one car of the fleet, once the fleet has loaded.
class CarPickerField extends StatelessWidget {
  const CarPickerField({
    super.key,
    required this.form,
    required this.emptyMessage,
    this.noteFor,
  });

  final CarDatesFormViewModel form;

  /// Shown when the fleet has no cars.
  final String emptyMessage;

  /// Extra words after a car's price.
  final String Function(Car car)? noteFor;

  String _label(Car car) {
    final price = (car.pricePerDay ?? 0).toStringAsFixed(0);
    final note = noteFor?.call(car) ?? '';
    return '${car.brand} ${car.name} · '
            '${tr('egpPerDay', args: {'amount': price})} $note'
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    if (form.error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(friendlyError(form.error), style: darkErrorStyle),
      );
    }
    if (form.isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (form.cars.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          emptyMessage,
          style: const TextStyle(color: Colors.redAccent),
        ),
      );
    }
    return DarkDropdownField(
      value: form.selectedCar?.id,
      options: {for (final car in form.cars) car.id: _label(car)},
      decoration: darkInputDecoration(tr('carFallback')),
      hint: tr('selectCar'),
      validator: (id) => id == null ? tr('required') : null,
      onChanged: form.selectCar,
    );
  }
}

/// The two date buttons; only today and later can be picked.
class RentalDateFields extends StatelessWidget {
  const RentalDateFields({
    super.key,
    required this.form,
    required this.pickupLabel,
  });

  final CarDatesFormViewModel form;
  final String pickupLabel;

  Future<DateTime?> _pick(BuildContext context, DateTime? current) {
    final now = DateTime.now();
    final initial = current ?? now;
    return showDatePicker(
      context: context,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: DateTime(2035),
      initialDate: initial.isBefore(now) ? now : initial,
    );
  }

  Future<void> _pickPickup(BuildContext context) async {
    final date = await _pick(context, form.pickupDate);
    if (date != null && context.mounted) form.pickupDate = date;
  }

  Future<void> _pickReturn(BuildContext context) async {
    final date = await _pick(context, form.returnDate ?? form.pickupDate);
    if (date != null && context.mounted) form.returnDate = date;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        PickerButton.date(
          label: pickupLabel,
          date: form.pickupDate,
          onTap: () => _pickPickup(context),
        ),
        PickerButton.date(
          label: tr('selectReturnDate'),
          date: form.returnDate,
          onTap: () => _pickReturn(context),
        ),
      ],
    );
  }
}

/// "3 day(s) × 4500 = 13500", once a car and both dates are known.
class RentalTotalText extends StatelessWidget {
  const RentalTotalText({
    super.key,
    required this.days,
    required this.pricePerDay,
    required this.total,
  });

  final int days;
  final double pricePerDay;
  final double total;

  @override
  Widget build(BuildContext context) {
    if (days <= 0 || pricePerDay <= 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        tr(
          'daySEgpEgp',
          args: {
            '_days': '$days',
            'toStringAsFixed': pricePerDay.toStringAsFixed(0),
            'toStringAsFixed2': total.toStringAsFixed(0),
          },
        ),
        style: const TextStyle(color: Colors.orange),
      ),
    );
  }
}
