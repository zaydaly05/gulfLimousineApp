import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/widgets/status_pill.dart';
import '../../bookings/utils/booking_fields.dart';
import '../../traffic_violations/services/traffic_violation_service.dart';
import '../../traffic_violations/widgets/traffic_violations_admin_panel.dart';
import '../services/complimentary_rental_service.dart';

/// Admin: one car lent for free, with its tickets and what can be done
/// with it.
class GiftCard extends StatelessWidget {
  const GiftCard({
    super.key,
    required this.id,
    required this.gift,
    required this.overdue,
    required this.onCancel,
    required this.onEnd,
    required this.onDelete,
  });

  final String id;
  final Map<String, dynamic> gift;

  /// Still out after its end date.
  final bool overdue;
  final VoidCallback onCancel;
  final VoidCallback onEnd;
  final VoidCallback onDelete;

  String get _status => (gift['status'] ?? 'active').toString();

  Color get _statusColor => switch (_status) {
    _ when overdue => Colors.red,
    'completed' => Colors.green,
    'cancelled' => Colors.grey,
    _ => Colors.orange,
  };

  String get _carName {
    final name = [
      gift['brand'],
      gift['car_name'] ?? gift['carName'],
    ].where((part) => part != null && part.toString().isNotEmpty).join(' ');
    return name.isEmpty ? tr('carFallback') : name;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.grey.shade900,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _heading(),
            const SizedBox(height: 10),
            ..._details(),
            const SizedBox(height: 12),
            TrafficViolationsAdminPanel(
              sourceType: TrafficViolationService.sourceGift,
              rentalId: id,
              rentalData: gift,
            ),
            if (_status == 'active') ...[
              const SizedBox(height: 12),
              _activeActions(),
            ] else
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: onDelete,
                  child: Text(
                    tr('delete'),
                    style: const TextStyle(color: Colors.redAccent),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _heading() {
    return Row(
      children: [
        const Icon(Icons.card_giftcard, color: Colors.orange),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            _carName,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
        StatusPill(
          label: overdue ? tr('overdue') : statusLabel(_status).toUpperCase(),
          color: _statusColor,
        ),
      ],
    );
  }

  List<Widget> _details() {
    final light = TextStyle(color: Colors.grey.shade400);
    final reason = (gift['reason'] ?? 'complimentary').toString();
    final phone = (gift['phone'] ?? '').toString();
    final notes = (gift['notes'] ?? '').toString();
    return [
      Text(
        tr(
          'forName',
          args: {'name': '${gift['recipientName'] ?? tr('guest')}'},
        ),
        style: TextStyle(color: Colors.grey.shade300),
      ),
      if (phone.isNotEmpty) Text('${tr('phone')}: ${ltr(phone)}', style: light),
      Text(
        tr('typeLabel', args: {'type': giftReasonLabel(reason)}),
        style: light,
      ),
      if (_period() case final period?) Text(period, style: light),
      if (_value() case final value?)
        Text(
          value,
          style: const TextStyle(
            color: Colors.orange,
            fontWeight: FontWeight.w600,
          ),
        ),
      if (notes.isNotEmpty)
        Text(
          tr('noteLabel', args: {'note': notes}),
          style: TextStyle(color: Colors.grey.shade500),
        ),
    ];
  }

  /// When the car is lent and for how long, or null when no date is known.
  String? _period() {
    final start = _date(gift['startDate']);
    final end = _date(gift['endDate']);
    if (start.isEmpty && end.isEmpty) return null;
    final period = tr('periodLabel', args: {'start': start, 'end': end});
    final days = gift['days'];
    if (days == null) return period;
    return '$period · ${tr('daysCount', args: {'n': '$days'})}';
  }

  static String _date(Object? value) {
    final date = timestampDate(value);
    return date == null ? '' : DateFormat('dd MMM yyyy').format(date);
  }

  /// What the gift is worth, or null when that is not known.
  String? _value() {
    final total = ComplimentaryRentalService.giftedValue(gift);
    if (total <= 0) return null;
    final price = (gift['price_per_day'] as num?)?.toDouble() ?? 0;
    if (price <= 0) return tr('giftValueOnly', args: {'total': egp(total)});
    return tr(
      'giftValueCalc',
      args: {
        'days': '${gift['days']}',
        'price': egp(price),
        'total': egp(total),
      },
    );
  }

  Widget _activeActions() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(onPressed: onCancel, child: Text(tr('cancel'))),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            onPressed: onEnd,
            child: Text(
              tr('endRental'),
              style: const TextStyle(color: Colors.black),
            ),
          ),
        ),
      ],
    );
  }
}
