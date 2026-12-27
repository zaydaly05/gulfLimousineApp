import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/widgets/dark_summary.dart';
import '../services/traffic_violation_filter.dart';
import '../services/traffic_violation_service.dart';

/// Totals, search box and status/source chips above the tickets list.
class ViolationsHeader extends StatelessWidget {
  const ViolationsHeader({
    super.key,
    required this.pendingTotal,
    required this.paidTotal,
    required this.filter,
    required this.onFilterChanged,
    required this.nothingMatches,
  });

  final double pendingTotal;
  final double paidTotal;
  final TrafficViolationFilter filter;
  final ValueChanged<TrafficViolationFilter> onFilterChanged;
  final bool nothingMatches;

  @override
  Widget build(BuildContext context) {
    Widget statusChip(String label, String value) => DarkFilterChip(
      label: label,
      selected: filter.status == value,
      onSelected: () => onFilterChanged(filter.copyWith(status: value)),
    );
    Widget sourceChip(String label, String value) => DarkFilterChip(
      label: label,
      selected: filter.source == value,
      onSelected: () => onFilterChanged(filter.copyWith(source: value)),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('adminOnlyCustomersNeverSee'),
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: DarkTotalTile(tr('pending'), egp(pendingTotal))),
              const SizedBox(width: 10),
              Expanded(child: DarkTotalTile(tr('collected'), egp(paidTotal))),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: tr('searchCustomerPhoneCarTicket'),
              hintStyle: TextStyle(color: Colors.grey.shade500),
              prefixIcon: const Icon(Icons.search, color: Colors.orange),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.grey.shade700),
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: Colors.orange),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onChanged: (v) => onFilterChanged(filter.copyWith(query: v)),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              statusChip(tr('allStatus'), TrafficViolationFilter.all),
              statusChip(tr('pending'), 'pending'),
              statusChip(tr('paidLabel'), 'paid'),
              statusChip(tr('waived'), 'waived'),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              sourceChip(tr('allRentals'), TrafficViolationFilter.all),
              sourceChip(
                tr('paidRentals'),
                TrafficViolationService.sourceBooking,
              ),
              sourceChip(tr('giftCars'), TrafficViolationService.sourceGift),
            ],
          ),
          if (nothingMatches)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Center(
                child: Text(
                  tr('noTrafficViolationsMatchThese'),
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
