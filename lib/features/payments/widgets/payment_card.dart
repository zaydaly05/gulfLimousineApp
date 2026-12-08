import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/widgets/status_pill.dart';
import '../models/payment.dart';

/// One payment in the admin list. Manual transfers waiting for a check get
/// Reject / Confirm buttons.
class PaymentCard extends StatelessWidget {
  const PaymentCard({super.key, required this.payment, required this.onVerify});

  final Payment payment;
  final void Function({required bool approved}) onVerify;

  static Color statusColor(String status) => switch (status) {
    'paid' => Colors.green,
    'failed' || 'rejected' => Colors.red,
    _ => Colors.orange,
  };

  @override
  Widget build(BuildContext context) {
    final p = payment;
    final detail = TextStyle(color: Colors.grey.shade400);
    final paidAt = p.paidAt;

    return Card(
      color: Colors.grey.shade900,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  egp(p.amount),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                StatusPill(
                  label: context
                      .t(p.status.isEmpty ? 'status' : p.status.toLowerCase())
                      .toUpperCase(),
                  color: statusColor(p.status),
                  fontSize: 12,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text('${context.t('email')}: ${ltr(p.email)}', style: detail),
            Text(
              '${context.t('paymentMethod')}: ${paymentMethodLabel(p.method)}',
              style: detail,
            ),
            Text(
              '${tr('date')}: ${paidAt == null ? '' : DateFormat('dd MMM yyyy - hh:mm a').format(paidAt)}',
              style: TextStyle(color: Colors.grey.shade500),
            ),
            if (p.reference.isNotEmpty)
              SelectableText(
                '${context.t('transactionId')}: ${p.reference}',
                style: detail,
              ),
            if (p.payerPhone.isNotEmpty)
              SelectableText(
                '${context.t('sentFrom')}: ${p.payerPhone}',
                style: detail,
              ),
            // Manual transfers: the admin checks the InstaPay/wallet
            // statement, then decides.
            if (p.needsVerification) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => onVerify(approved: false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                      ),
                      child: Text(context.t('reject')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => onVerify(approved: true),
                      child: Text(context.t('confirmReceived')),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
