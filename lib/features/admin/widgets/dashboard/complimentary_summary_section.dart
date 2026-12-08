import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../../core/l10n/locale_service.dart';
import '../../../complimentary/views/add_complimentary_rental_screen.dart';
import '../../../complimentary/views/complimentary_rentals_screen.dart';
import '../../../complimentary/services/complimentary_rental_service.dart';
import '../../../bookings/utils/booking_fields.dart';
import 'dashboard_summary_panel.dart';

/// Gifted-car totals for this month and year, plus the cars currently out.
class ComplimentarySummarySection extends StatefulWidget {
  const ComplimentarySummarySection({super.key});

  @override
  State<ComplimentarySummarySection> createState() =>
      _ComplimentarySummarySectionState();
}

class _ComplimentarySummarySectionState
    extends State<ComplimentarySummarySection> {
  late final _gifts = ComplimentaryRentalService.collection.snapshots();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: _gifts,
      builder: (context, snapshot) {
        final totals = _GiftTotals.of(snapshot.data?.docs ?? const []);
        final carsOut = totals.active.isEmpty
            ? ''
            : ' · ${tr('carsOut', args: {'n': '${totals.active.length}'})}';
        return DashboardSummaryPanel(
          icon: Icons.card_giftcard,
          title: context.t('complimentaryGiftCars'),
          summary:
              '${context.t('thisMonthGifted')}: ${egp(totals.month)} · '
              '${context.t('thisYear')}: ${egp(totals.year)}$carsOut',
          managePage: const ComplimentaryRentalsScreen(),
          emptyTitle: context.t('grantComplimentaryCar'),
          emptySubtitle: context.t('chooseRecipientCarDuration'),
          emptyPage: const AddComplimentaryRentalScreen(),
          items: totals.active.take(3).map((data) {
            final car = resolveBookingCar(data);
            final brand = (data['brand'] ?? '').toString();
            final label = [if (brand.isNotEmpty) brand, car].join(' ');
            return DashboardSummaryItem(
              icon: Icons.card_giftcard,
              title: data['recipientName']?.toString() ?? context.t('guest'),
              subtitle:
                  '$label · ${tr('untilDate', args: {'date': formatBookingDate(data['endDate'])})}',
              amount: egp(ComplimentaryRentalService.giftedValue(data)),
            );
          }).toList(),
        );
      },
    );
  }
}

/// Gifted value this month and this year (cancelled gifts excluded), and
/// the gifts that are still active.
class _GiftTotals {
  _GiftTotals._(this.month, this.year, this.active);

  final double month;
  final double year;
  final List<Map<String, dynamic>> active;

  factory _GiftTotals.of(List<QueryDocumentSnapshot> docs) {
    final now = DateTime.now();
    var month = 0.0;
    var year = 0.0;
    final active = <Map<String, dynamic>>[];
    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final status = (data['status'] ?? '').toString();
      if (status == 'active') active.add(data);
      if (status == 'cancelled') continue;
      final date =
          timestampDate(data['startDate']) ?? timestampDate(data['createdAt']);
      if (date == null || date.year != now.year) continue;
      final value = ComplimentaryRentalService.giftedValue(data);
      year += value;
      if (date.month == now.month) month += value;
    }
    return _GiftTotals._(month, year, active);
  }
}
