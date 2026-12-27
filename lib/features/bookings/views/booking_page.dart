import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../data/models/geo_location.dart';
import '../../fleet/widgets/car_photo.dart';
import '../../payments/views/payment_screen.dart';
import '../../trips/views/map_location_picker.dart';
import '../view_models/booking_form_view_model.dart';
import '../widgets/booking_form_rows.dart';
import '../widgets/fleet_picker.dart';
import '../widgets/price_summary.dart';

/// Booking form for one car: dates, places, how many and which colours.
/// Opens full screen (the car card expands into it) with the car's photo
/// on top.
class BookingPage extends StatefulWidget {
  final Map<String, dynamic> car;

  const BookingPage({super.key, required this.car});

  /// The continue-to-payment button.
  static const continueKey = ValueKey('booking-continue');

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  late final _vm = BookingFormViewModel(widget.car);

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  void _move(int index, int delta) {
    if (_vm.move(index, delta)) unawaited(Haptics.selection());
  }

  Future<void> _pickDate(bool isPickup) async {
    final now = DateTime.now();
    final last = DateUtils.dateOnly(now.add(const Duration(days: 365)));
    final pickupDate = _vm.pickupDate;
    final initial = isPickup
        ? (pickupDate ?? now)
        : (_vm.returnDate ??
              pickupDate?.add(const Duration(days: 1)) ??
              now.add(const Duration(days: 1)));

    // Return can't be before pickup, so start its calendar at the pickup date.
    final first = !isPickup && pickupDate != null ? pickupDate : now;
    // Keep the initial date inside [first, last]; e.g. a pickup on the last
    // bookable day would otherwise put the return calendar past lastDate.
    var start = initial.isBefore(first) ? first : initial;
    if (start.isAfter(last)) start = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: start,
      firstDate: first,
      lastDate: last,
    );
    if (picked == null || !mounted) return;
    unawaited(Haptics.selection());

    if (isPickup) {
      await _vm.setPickupDate(picked, last: last);
    } else {
      await _vm.setReturnDate(picked);
    }
  }

  Future<void> _pickLocation({required bool isPickup}) async {
    final result = await Navigator.push<GeoLocation>(
      context,
      MaterialPageRoute(
        builder: (_) => MapLocationPicker(
          title: isPickup
              ? context.t('pickupLocation')
              : context.t('dropoffLocation'),
          initial: isPickup ? _vm.pickupLocation : _vm.dropoffLocation,
        ),
      ),
    );
    if (result == null || !mounted) return;
    if (isPickup) {
      _vm.pickupLocation = result;
    } else {
      _vm.dropoffLocation = result;
    }
  }

  void _proceedToPayment() {
    if (_vm.problem() case final problem?) {
      ScaffoldMessenger.of(context).showInfo(problem);
      return;
    }
    final rental = _vm.rental();

    // Payment opens on top: Back returns to this form, still filled in.
    unawaited(
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => PaymentScreen(rental: rental)))
      // Back from payment: the form is kept, but cars may have been
      // booked meanwhile, so check availability again.
      .then((_) {
        if (mounted) unawaited(_vm.refreshAvailability());
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd MMM yyyy');

    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          leading: const BackButton(),
          title: Text(widget.car['name']?.toString() ?? ''),
        ),
        body: SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + 20,
          ),
          child: EntranceCascade(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PhotoSettle(
                child: CarPhoto(
                  imageUrl: widget.car['imageUrl']?.toString(),
                  height: 200,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.car['name']?.toString() ?? '',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${widget.car['brand'] ?? ''} · ${tr('egpPerDay', args: {'amount': _vm.pricePerDay.toStringAsFixed(0)})}',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                    const SizedBox(height: 20),
                    BookingDateRow(
                      label: context.t('pickupDate'),
                      value: _vm.pickupDate != null
                          ? dateFmt.format(_vm.pickupDate!)
                          : context.t('selectDate'),
                      onTap: () => _pickDate(true),
                    ),
                    const SizedBox(height: 12),
                    BookingDateRow(
                      label: context.t('returnDateLabel'),
                      value: _vm.returnDate != null
                          ? dateFmt.format(_vm.returnDate!)
                          : context.t('selectDate'),
                      onTap: () => _pickDate(false),
                    ),
                    const SizedBox(height: 12),
                    BookingLocationRow(
                      icon: Icons.place,
                      label: context.t('pickupLocation'),
                      address: _vm.pickupLocation == null
                          ? context.t('selectOnMap')
                          : addressLabel(_vm.pickupLocation!.address),
                      onTap: () => _pickLocation(isPickup: true),
                    ),
                    const SizedBox(height: 12),
                    BookingLocationRow(
                      icon: Icons.flag,
                      label: context.t('dropoffLocation'),
                      address: _vm.dropoffLocation == null
                          ? context.t('selectOnMap')
                          : addressLabel(_vm.dropoffLocation!.address),
                      iconColor: Colors.blue,
                      onTap: () => _pickLocation(isPickup: false),
                    ),
                    // Opens smoothly as the dates bring in cars and a price.
                    AnimatedSize(
                      duration: resolveDuration(context, MotionTokens.medium),
                      curve: MotionTokens.transition,
                      alignment: Alignment.topCenter,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_vm.days > 0)
                            FleetPicker(
                              availability: _vm.availability,
                              checking: _vm.isChecking,
                              error: _vm.availabilityError,
                              onRetry: _vm.refreshAvailability,
                              quantity: _vm.quantity,
                              onQuantityChanged: (n) {
                                unawaited(Haptics.selection());
                                _vm.quantity = n;
                              },
                              priority: _vm.priority,
                              onMove: _move,
                            ),
                          if (_vm.days > 0) ...[
                            const SizedBox(height: 16),
                            PriceSummary(
                              days: _vm.days,
                              quantity: _vm.quantity,
                              pricePerDay: _vm.pricePerDay,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        key: BookingPage.continueKey,
                        onPressed: _proceedToPayment,
                        child: Text(context.t('continueToPayment')),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
