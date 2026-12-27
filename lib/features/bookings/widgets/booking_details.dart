import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../data/models/fleet.dart';
import '../../trips/services/km_billing_service.dart';
import '../utils/booking_fields.dart';
import '../utils/booking_progress.dart';
import 'condition_video_chips.dart';

/// The facts of a customer's booking, one per line; what is not known yet
/// is left out.
class BookingDetails extends StatelessWidget {
  const BookingDetails({super.key, required this.progress});

  final BookingProgress progress;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ..._rental(context),
        ..._places(context),
        ..._chauffeurAndTrip(context),
        ..._mileage(context),
        ..._charges(context),
        if (progress.isAgreementSigned)
          _Fact(Icons.verified, tr('rentalAgreement'), tr('signedEmailed')),
        if (progress.hasPickupVideo || progress.hasReturnVideo) ...[
          const SizedBox(height: 8),
          Text(
            tr('conditionVideos'),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          ConditionVideoChips(
            booking: progress.data,
            carName: resolveBookingCar(progress.data),
          ),
        ],
      ],
    );
  }

  List<Widget> _rental(BuildContext context) {
    final data = progress.data;
    final fleet = Fleet.bookingSummary(data);
    return [
      if (progress.pickupLabel.isNotEmpty)
        _Fact(Icons.event, context.t('pickup'), progress.pickupLabel),
      if (progress.returnLabel.isNotEmpty)
        _Fact(
          Icons.event_available,
          context.t('returnDate'),
          progress.returnLabel,
        ),
      if (data['days'] case final days?)
        _Fact(
          Icons.timelapse,
          context.t('duration'),
          '$days ${context.t('days')}',
        ),
      if (data['total_amount'] case final Object total)
        _Fact(Icons.payments_outlined, context.t('total'), _wholeEgp(total)),
      if (data['payment_method'] case final method?)
        _Fact(
          Icons.credit_card,
          context.t('paidVia'),
          paymentMethodLabel(method.toString()),
        ),
      if (fleet.isNotEmpty)
        _Fact(Icons.directions_car, context.t('cars'), fleet),
      if (progress.paymentStatusKey case final key?)
        _Fact(Icons.receipt_long, context.t('payment'), context.t(key)),
    ];
  }

  List<Widget> _places(BuildContext context) => [
    if (progress.pickupLocation case final place?)
      _Fact(Icons.place, context.t('from'), addressLabel(place.address)),
    if (progress.dropoffLocation case final place?)
      _Fact(Icons.flag, context.t('to'), addressLabel(place.address)),
  ];

  List<Widget> _chauffeurAndTrip(BuildContext context) => [
    if (progress.hasChauffeur)
      _Fact(Icons.person, context.t('chauffeur'), progress.chauffeurName),
    if (progress.canContactChauffeur)
      _Fact(Icons.phone, context.t('driverPhone'), progress.chauffeurPhone),
    if (progress.tripStatus.isNotEmpty)
      _Fact(Icons.route, context.t('trip'), statusLabel(progress.tripStatus)),
  ];

  List<Widget> _mileage(BuildContext context) {
    final (driven, allowed) = (progress.drivenKm, progress.allowedKm);
    return [
      if (progress.startKm case final km?)
        _Fact(Icons.speed, context.t('pickupKm'), '$km'),
      if (progress.endKm case final km?)
        _Fact(Icons.speed, context.t('returnKm'), '$km'),
      if (driven != null && allowed != null)
        _Fact(
          Icons.straighten,
          context.t('distance'),
          tr(
            'kmDrivenAllowed',
            args: {'driven': '$driven', 'allowed': '$allowed'},
          ),
        ),
      if (progress.extraKm case final km?)
        _Fact(
          Icons.add_road,
          context.t('extraKm'),
          tr(
            'extraKmRate',
            args: {
              'km': '$km',
              'rate': KmBillingService.extraKmRateEgp.toStringAsFixed(0),
            },
          ),
        ),
    ];
  }

  List<Widget> _charges(BuildContext context) {
    final data = progress.data;
    final extraCharge = progress.extraKmCharge;
    final finalAmount = data['final_amount'];
    return [
      if (extraCharge != null)
        _Fact(Icons.receipt_long, context.t('extraKmCharge'), egp(extraCharge)),
      if (finalAmount is Object && progress.endKm != null)
        _Fact(Icons.payments, context.t('finalTotal'), _wholeEgp(finalAmount)),
      if (extraCharge != null && data['extraKmPaymentStatus'] != null)
        _Fact(
          Icons.account_balance_wallet_outlined,
          context.t('extraKmStatus'),
          extraKmPaymentStatusLabel(data),
        ),
    ];
  }

  static String _wholeEgp(Object amount) =>
      egp(amount is num ? amount.toStringAsFixed(0) : amount);
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.grey.shade600),
          const SizedBox(width: 10),
          Text('$label: ', style: TextStyle(color: Colors.grey.shade700)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
