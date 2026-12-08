import 'package:flutter/material.dart';

import '../../../../core/l10n/locale_service.dart';
import '../../../traffic_violations/services/traffic_violation_service.dart';
import '../../../traffic_violations/views/traffic_violations_screen.dart';
import 'dashboard_summary_panel.dart';

/// Unpaid traffic tickets: how many, how much, and the first few.
class TrafficViolationsSummarySection extends StatefulWidget {
  const TrafficViolationsSummarySection({super.key});

  @override
  State<TrafficViolationsSummarySection> createState() =>
      _TrafficViolationsSummarySectionState();
}

class _TrafficViolationsSummarySectionState
    extends State<TrafficViolationsSummarySection> {
  late final _violations = TrafficViolationService.watchAll();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: _violations,
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];
        final pending = docs
            .where((doc) => TrafficViolationService.isPending(doc.data()))
            .toList();
        final pendingAmount = TrafficViolationService.pendingTotal(docs);
        return DashboardSummaryPanel(
          icon: Icons.gavel,
          title: context.t('trafficViolations'),
          summary: pending.isEmpty
              ? context.t('noPendingTickets')
              : context.t(
                  'unpaidTickets',
                  args: {
                    'count': '${pending.length}',
                    'amount': pendingAmount.toStringAsFixed(0),
                  },
                ),
          managePage: const TrafficViolationsScreen(),
          emptyTitle: context.t('addTrafficViolation'),
          emptySubtitle: context.t('adminOnlyCharge'),
          emptyPage: const TrafficViolationsScreen(),
          items: pending.take(3).map((doc) {
            final data = doc.data();
            final isGift =
                (data['sourceType'] ?? '') ==
                TrafficViolationService.sourceGift;
            return DashboardSummaryItem(
              icon: isGift ? Icons.card_giftcard : Icons.gavel,
              title: data['customerName']?.toString() ?? context.t('customer'),
              subtitle:
                  '${isGift ? context.t('gift') : context.t('rental')} · ${data['car_name'] ?? context.t('cars')}',
              amount: egp(TrafficViolationService.amountOf(data)),
            );
          }).toList(),
        );
      },
    );
  }
}
