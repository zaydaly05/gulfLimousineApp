import 'package:flutter/material.dart';

import '../../../core/l10n/content_labels.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/theme/app_theme.dart';
import '../services/traffic_violation_service.dart';

/// One of the customer's own traffic tickets, with a pay button while it
/// is unpaid.
class MyTicketCard extends StatelessWidget {
  const MyTicketCard({super.key, required this.ticket, required this.onPay});

  final Map<String, dynamic> ticket;
  final VoidCallback onPay;

  String get _status => (ticket['status'] ?? 'pending').toString();
  bool get _pending => _status == 'pending';

  /// The customer chose cash; the office still has to confirm it.
  bool get _awaitingCash =>
      _pending && (ticket['payment_method'] ?? '') == 'cash';

  String _text(String field) => (ticket[field] ?? '').toString();

  String _statusLabel(BuildContext context) {
    if (_awaitingCash) return tr('cashPending');
    final key = _pending ? 'unpaid' : _status.toLowerCase();
    return context.t(key).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final date = TrafficViolationService.violationDateLabel(ticket);
    final amount = egp(TrafficViolationService.amountOf(ticket));
    final number = _text('ticketNumber');
    final description = violationText(ticket);
    final location = _text('location');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading(context),
            const SizedBox(height: 8),
            Text(
              date.isEmpty ? amount : '$amount · $date',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppTheme.accent,
              ),
            ),
            if (number.isNotEmpty) Text('${tr('ticket')}: $number'),
            if (description.isNotEmpty) Text(description),
            if (location.isNotEmpty)
              Text('${context.t('location')}: $location'),
            if (_awaitingCash) ...[
              const SizedBox(height: 8),
              Text(tr('cashPaymentSubmittedWaitingFor')),
            ] else if (_pending) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accent,
                  ),
                  onPressed: onPay,
                  child: Text(
                    context.t('payNow'),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _heading(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.gavel, color: AppTheme.accent),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            ticket['car_name']?.toString() ?? context.t('cars'),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ),
        Text(
          _statusLabel(context),
          style: TextStyle(
            color: _pending ? Colors.orange : Colors.green,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
