import 'package:flutter/material.dart';

import '../../../core/l10n/content_labels.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/widgets/status_colors.dart';
import '../../../core/widgets/status_pill.dart';
import '../services/traffic_violation_service.dart';

/// One traffic ticket in the admin list, with mark-paid / waive / delete.
class ViolationCard extends StatelessWidget {
  const ViolationCard({super.key, required this.id, required this.data});

  final String id;
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final status = (data['status'] ?? 'pending').toString();
    final dateLabel = TrafficViolationService.violationDateLabel(data);
    final isGift =
        (data['sourceType'] ?? '') == TrafficViolationService.sourceGift;

    return Card(
      color: Colors.grey.shade900,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isGift ? Icons.card_giftcard : Icons.directions_car,
                  color: Colors.orange,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    data['customerName']?.toString() ?? tr('customer'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                StatusPill(
                  label: statusLabel(status).toUpperCase(),
                  color: violationStatusColor(status),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${egp(TrafficViolationService.amountOf(data))}'
              '${dateLabel.isEmpty ? '' : ' · $dateLabel'}',
              style: const TextStyle(
                color: Colors.orange,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '${isGift ? tr('giftCar') : tr('rental')} · ${data['car_name'] ?? tr('carFallback')}',
              style: TextStyle(color: Colors.grey.shade400),
            ),
            if ((data['phone'] ?? '').toString().isNotEmpty)
              Text(
                '${tr('phone')}: ${ltr(data['phone'])}',
                style: TextStyle(color: Colors.grey.shade400),
              ),
            if ((data['ticketNumber'] ?? '').toString().isNotEmpty)
              Text(
                '${tr('ticket')}: ${data['ticketNumber']}',
                style: TextStyle(color: Colors.grey.shade400),
              ),
            if (violationText(data).isNotEmpty)
              Text(
                violationText(data),
                style: TextStyle(color: Colors.grey.shade500),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                if (status != 'paid')
                  TextButton(
                    onPressed: () =>
                        TrafficViolationService.setStatus(id, 'paid'),
                    child: Text(tr('markPaid')),
                  ),
                if (status == 'pending')
                  TextButton(
                    onPressed: () =>
                        TrafficViolationService.setStatus(id, 'waived'),
                    child: Text(tr('waive')),
                  ),
                const Spacer(),
                TextButton(
                  onPressed: () => TrafficViolationService.delete(id),
                  child: Text(
                    tr('delete'),
                    style: TextStyle(color: Colors.redAccent),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
