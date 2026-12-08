import 'package:cloud_firestore/cloud_firestore.dart';

/// A recorded payment, typed.
class Payment {
  const Payment(this.id, this.data);

  final String id;
  final Map<String, dynamic> data;

  num? get amount => data['amount'] is num ? data['amount'] as num : null;
  String get status => _text('status');
  String get method => _text('method');
  String get email => _text('user_email');
  String get reference => _text('reference');
  String get payerPhone => _text('payer_phone');
  String get bookingId => _text('booking_id');

  /// An InstaPay or wallet transfer the admin still has to check.
  bool get needsVerification => status == 'awaiting_verification';

  DateTime? get paidAt {
    final value = data['payment_date'];
    return value is Timestamp ? value.toDate() : null;
  }

  String _text(String key) => (data[key] ?? '').toString();
}
