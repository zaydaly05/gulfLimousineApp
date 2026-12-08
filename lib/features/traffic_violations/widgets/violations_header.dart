import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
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
    Widget statusChip(String label, String value) => _FilterChip(
      label: label,
      selected: filter.status == value,
      onSelected: () => onFilterChanged(filter.copyWith(status: value)),
    );
    Widget sourceChip(String label, String value) => _FilterChip(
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
              Expanded(child: _TotalTile(tr('pending'), egp(pendingTotal))),
              const SizedBox(width: 10),
              Expanded(child: _TotalTile(tr('collected'), egp(paidTotal))),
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

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: Colors.orange,
      backgroundColor: Colors.grey.shade900,
      labelStyle: TextStyle(
        color: selected ? Colors.black : Colors.white,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(color: selected ? Colors.orange : Colors.grey.shade700),
      onSelected: (_) {
        unawaited(Haptics.selection());
        onSelected();
      },
    );
  }
}

class _TotalTile extends StatelessWidget {
  const _TotalTile(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.orange,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}
