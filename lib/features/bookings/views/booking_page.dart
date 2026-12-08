import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../data/models/geo_location.dart';
import '../../../core/motion/motion.dart';
import '../services/booking_service.dart';
import '../../../core/errors/friendly_error.dart';
import '../utils/rental_dates.dart';
import '../../../core/widgets/app_feedback.dart';
import '../widgets/booking_form_rows.dart';
import '../widgets/fleet_picker.dart';
import '../widgets/price_summary.dart';
import '../../fleet/widgets/car_photo.dart';
import '../../trips/views/map_location_picker.dart';
import '../../payments/views/payment_screen.dart';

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
  DateTime? pickupDate;
  DateTime? returnDate;
  GeoLocation? pickupLocation;
  GeoLocation? dropoffLocation;

  /// Free cars per colour for the chosen dates (from the server).
  FleetAvailability? _avail;
  bool _checking = false;
  String? _availError;
  int _availRequest = 0;
  int _quantity = 1;

  /// Colours in the customer's order of preference.
  List<String> _priority = [];

  double get _pricePerDay =>
      (widget.car['pricePerDay'] as num?)?.toDouble() ?? 0;

  int get _days {
    if (pickupDate == null || returnDate == null) return 0;
    return RentalDates.rentalDays(pickupDate!, returnDate!);
  }

  Future<void> _refreshAvailability() async {
    if (pickupDate == null || returnDate == null) return;
    final request = ++_availRequest; // ignore answers to older date choices
    setState(() {
      _checking = true;
      _availError = null;
      // Forget the previous dates' answer: if this check fails, the old
      // availability must not let the customer continue.
      _avail = null;
    });
    try {
      final avail = await BookingService.availability(
        carId: widget.car['id'] as String,
        pickup: pickupDate!,
        returnDate: returnDate!,
      );
      if (!mounted || request != _availRequest) return;
      final names = [
        for (final c in avail.colors)
          if (c.name.isNotEmpty) c.name,
      ];
      setState(() {
        _avail = avail;
        _quantity = _quantity.clamp(
          1,
          avail.totalAvailable < 1 ? 1 : avail.totalAvailable,
        );
        // Keep the customer's order; new colours go last, most free first.
        final kept = [
          for (final n in _priority)
            if (names.contains(n)) n,
        ];
        final added = [
          for (final n in names)
            if (!kept.contains(n)) n,
        ]..sort((a, b) => avail.freeOf(b).compareTo(avail.freeOf(a)));
        _priority = [...kept, ...added];
      });
    } catch (e) {
      // Server refusals, timeouts and lost connections alike.
      if (mounted && request == _availRequest) {
        setState(() => _availError = friendlyError(e));
      }
    } finally {
      if (mounted && request == _availRequest) {
        setState(() => _checking = false);
      }
    }
  }

  void _move(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _priority.length) return;
    unawaited(Haptics.selection());
    setState(() {
      final item = _priority.removeAt(index);
      _priority.insert(target, item);
    });
  }

  Future<void> _pickDate(bool isPickup) async {
    final now = DateTime.now();
    final last = DateUtils.dateOnly(now.add(const Duration(days: 365)));
    final initial = isPickup
        ? (pickupDate ?? now)
        : (returnDate ??
              pickupDate?.add(const Duration(days: 1)) ??
              now.add(const Duration(days: 1)));

    // Return can't be before pickup, so start its calendar at the pickup date.
    final first = !isPickup && pickupDate != null ? pickupDate! : now;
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

    setState(() {
      if (isPickup) {
        pickupDate = picked;
        if (returnDate != null && returnDate!.isBefore(picked)) {
          final next = picked.add(const Duration(days: 1));
          returnDate = next.isAfter(last) ? picked : next;
        }
      } else {
        returnDate = picked;
      }
    });
    await _refreshAvailability();
  }

  Future<void> _pickLocation({required bool isPickup}) async {
    final result = await Navigator.push<GeoLocation>(
      context,
      MaterialPageRoute(
        builder: (_) => MapLocationPicker(
          title: isPickup
              ? context.t('pickupLocation')
              : context.t('dropoffLocation'),
          initial: isPickup ? pickupLocation : dropoffLocation,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      if (isPickup) {
        pickupLocation = result;
      } else {
        dropoffLocation = result;
      }
    });
  }

  void _proceedToPayment() {
    if (pickupDate == null || returnDate == null) {
      ScaffoldMessenger.of(context)
          .showInfo(context.t('selectPickupReturnDates'));
      return;
    }
    if (returnDate!.isBefore(pickupDate!)) {
      ScaffoldMessenger.of(context).showInfo(context.t('returnAfterPickup'));
      return;
    }
    if (_days < 1) {
      ScaffoldMessenger.of(context).showInfo(context.t('rentalMinDay'));
      return;
    }
    if (pickupLocation == null || dropoffLocation == null) {
      ScaffoldMessenger.of(context)
          .showInfo(context.t('selectPickupDropoffLoc'));
      return;
    }
    if (_availError case final error?) {
      ScaffoldMessenger.of(context).showInfo(error);
      return;
    }
    final avail = _avail;
    if (avail == null || _checking) {
      ScaffoldMessenger.of(context).showInfo(context.t('checkingAvailability'));
      return;
    }
    if (avail.totalAvailable < _quantity) {
      ScaffoldMessenger.of(context).showInfo(context.t('noCarsFree'));
      return;
    }

    final rental = RentalDetails(
      carId: widget.car['id'] as String,
      carName: widget.car['name'] as String,
      brand: widget.car['brand'] as String? ?? '',
      pricePerDay: _pricePerDay,
      pickupDate: pickupDate!,
      returnDate: returnDate!,
      days: _days,
      pickupLocation: pickupLocation,
      dropoffLocation: dropoffLocation,
      quantity: _quantity,
      colorPreferences: avail.hasColors ? List.of(_priority) : const [],
    );

    // Payment opens on top: Back returns to this form, still filled in.
    unawaited(
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => PaymentScreen(rental: rental)))
      // Back from payment: the form is kept, but cars may have been
      // booked meanwhile, so check availability again.
      .then((_) {
        if (mounted) unawaited(_refreshAvailability());
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd MMM yyyy');

    return Scaffold(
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
            CarPhoto(imageUrl: widget.car['imageUrl']?.toString(), height: 200),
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
                    '${widget.car['brand'] ?? ''} · ${tr('egpPerDay', args: {'amount': _pricePerDay.toStringAsFixed(0)})}',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 20),
                  BookingDateRow(
                    label: context.t('pickupDate'),
                    value: pickupDate != null
                        ? dateFmt.format(pickupDate!)
                        : context.t('selectDate'),
                    onTap: () => _pickDate(true),
                  ),
                  const SizedBox(height: 12),
                  BookingDateRow(
                    label: context.t('returnDateLabel'),
                    value: returnDate != null
                        ? dateFmt.format(returnDate!)
                        : context.t('selectDate'),
                    onTap: () => _pickDate(false),
                  ),
                  const SizedBox(height: 12),
                  BookingLocationRow(
                    icon: Icons.place,
                    label: context.t('pickupLocation'),
                    address: pickupLocation == null
                        ? context.t('selectOnMap')
                        : addressLabel(pickupLocation!.address),
                    onTap: () => _pickLocation(isPickup: true),
                  ),
                  const SizedBox(height: 12),
                  BookingLocationRow(
                    icon: Icons.flag,
                    label: context.t('dropoffLocation'),
                    address: dropoffLocation == null
                        ? context.t('selectOnMap')
                        : addressLabel(dropoffLocation!.address),
                    iconColor: Colors.blue,
                    onTap: () => _pickLocation(isPickup: false),
                  ),
                  if (_days > 0)
                    FleetPicker(
                      availability: _avail,
                      checking: _checking,
                      error: _availError,
                      onRetry: _refreshAvailability,
                      quantity: _quantity,
                      onQuantityChanged: (n) {
                        unawaited(Haptics.selection());
                        setState(() => _quantity = n);
                      },
                      priority: _priority,
                      onMove: _move,
                    ),
                  if (_days > 0) ...[
                    const SizedBox(height: 16),
                    PriceSummary(
                      days: _days,
                      quantity: _quantity,
                      pricePerDay: _pricePerDay,
                    ),
                  ],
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
    );
  }
}
