import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/geo_location.dart';
import 'map_location_picker.dart';
import 'payment_screen.dart';
import '../services/booking_service.dart';
import '../widgets/car_photo.dart';
import '../widgets/expandable_address_row.dart';
import '../l10n/locale_service.dart';
import '../motion/motion.dart';
import '../utils/rental_dates.dart';
import '../theme/app_theme.dart';
import '../l10n/content_labels.dart';
import '../widgets/app_feedback.dart';
import '../utils/friendly_error.dart';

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

  double get _total => _pricePerDay * _days * _quantity;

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
        ]..sort((a, b) => _freeOf(avail, b).compareTo(_freeOf(avail, a)));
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

  static int _freeOf(FleetAvailability a, String name) =>
      a.colors.firstWhere((c) => c.name == name).available;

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

  /// How many cars, and colours in order of preference, for the dates.
  Widget _fleetSection(BuildContext context) {
    final avail = _avail;
    if (_checking) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Row(
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            Text(context.t('checkingAvailability')),
          ],
        ),
      );
    }
    if (_availError != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                _availError!,
                style: const TextStyle(color: Colors.red),
              ),
            ),
            TextButton(
              onPressed: _refreshAvailability,
              child: Text(context.t('retry')),
            ),
          ],
        ),
      );
    }
    if (avail == null) return const SizedBox.shrink();
    if (avail.totalAvailable == 0) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Text(
          context.t('noCarsFree'),
          style: const TextStyle(color: Colors.red),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.t('numberOfCars'),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      context.t(
                        'carsFreeOnDates',
                        args: {'n': '${avail.totalAvailable}'},
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: context.t('oneLess'),
                onPressed: _quantity > 1
                    ? () {
                        unawaited(Haptics.selection());
                        setState(() => _quantity--);
                      }
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text(
                '$_quantity',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                tooltip: context.t('oneMore'),
                onPressed: _quantity < avail.totalAvailable
                    ? () {
                        unawaited(Haptics.selection());
                        setState(() => _quantity++);
                      }
                    : null,
                icon: const Icon(
                  Icons.add_circle_outline,
                  color: AppTheme.accent,
                ),
              ),
            ],
          ),
          if (avail.hasColors) ...[
            const SizedBox(height: 12),
            Text(
              context.t('colourPreference'),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(
              context.t('colourPreferenceHint'),
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < _priority.length; i++)
              _colourRow(context, avail, i),
          ],
        ],
      ),
    );
  }

  Widget _colourRow(BuildContext context, FleetAvailability avail, int i) {
    final name = _priority[i];
    final free = _freeOf(avail, name);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsetsDirectional.only(start: 12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: AppTheme.accent,
            child: Text(
              '${i + 1}',
              style: const TextStyle(color: Colors.black, fontSize: 12),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              colourLabel(name),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: free == 0 ? Colors.grey : null,
              ),
            ),
          ),
          Text(
            free == 0
                ? context.t('noneFree')
                : context.t('freeCount', args: {'n': '$free'}),
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
          IconButton(
            tooltip: context.t('moveUp'),
            onPressed: i > 0 ? () => _move(i, -1) : null,
            icon: const Icon(Icons.arrow_upward, size: 20),
          ),
          IconButton(
            tooltip: context.t('moveDown'),
            onPressed: i < _priority.length - 1 ? () => _move(i, 1) : null,
            icon: const Icon(Icons.arrow_downward, size: 20),
          ),
        ],
      ),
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
        child: Column(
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
                  _DateRow(
                    label: context.t('pickupDate'),
                    value: pickupDate != null
                        ? dateFmt.format(pickupDate!)
                        : context.t('selectDate'),
                    onTap: () => _pickDate(true),
                  ),
                  const SizedBox(height: 12),
                  _DateRow(
                    label: context.t('returnDateLabel'),
                    value: returnDate != null
                        ? dateFmt.format(returnDate!)
                        : context.t('selectDate'),
                    onTap: () => _pickDate(false),
                  ),
                  const SizedBox(height: 12),
                  _LocationRow(
                    icon: Icons.place,
                    label: context.t('pickupLocation'),
                    address: pickupLocation == null
                        ? context.t('selectOnMap')
                        : addressLabel(pickupLocation!.address),
                    onTap: () => _pickLocation(isPickup: true),
                  ),
                  const SizedBox(height: 12),
                  _LocationRow(
                    icon: Icons.flag,
                    label: context.t('dropoffLocation'),
                    address: dropoffLocation == null
                        ? context.t('selectOnMap')
                        : addressLabel(dropoffLocation!.address),
                    iconColor: Colors.blue,
                    onTap: () => _pickLocation(isPickup: false),
                  ),
                  if (_days > 0) _fleetSection(context),
                  if (_days > 0) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.accent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              '$_days ${context.t('days')}'
                              '${_quantity > 1 ? ' × $_quantity ${context.t('carsCount')}' : ''}'
                              ' × ${egp(_pricePerDay)}',
                            ),
                          ),
                          Text(
                            egp(_total),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: AppTheme.accent,
                            ),
                          ),
                        ],
                      ),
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

class _DateRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _DateRow({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today, color: AppTheme.accent, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
                  Text(
                    value,
                    softWrap: true,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

class _LocationRow extends StatelessWidget {
  final String label;
  final String address;
  final VoidCallback onTap;
  final IconData icon;
  final Color iconColor;

  const _LocationRow({
    required this.label,
    required this.address,
    required this.onTap,
    this.icon = Icons.place,
    this.iconColor = AppTheme.accent,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 4),
                  ExpandableAddressText(text: address),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(Icons.chevron_right),
            ),
          ],
        ),
      ),
    );
  }
}
