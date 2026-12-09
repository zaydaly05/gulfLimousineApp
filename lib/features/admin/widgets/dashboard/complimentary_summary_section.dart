import 'package:flutter/material.dart';

import '../../../../core/l10n/locale_service.dart';
import '../../../bookings/utils/booking_fields.dart';
import '../../../complimentary/services/complimentary_rental_service.dart';
import '../../../complimentary/view_models/complimentary_rentals_view_model.dart';
import '../../../complimentary/views/add_complimentary_rental_screen.dart';
import '../../../complimentary/views/complimentary_rentals_screen.dart';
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
  final _vm = ComplimentaryRentalsViewModel();

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final totals = _vm.dashboard;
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
