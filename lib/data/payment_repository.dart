import 'package:cloud_firestore/cloud_firestore.dart';

import 'collections.dart';
import 'firestore_repository.dart';

/// Recorded payments and the payment-method settings.
class PaymentRepository extends FirestoreRepository {
  PaymentRepository([super.db]);

  /// The app-wide repository; tests may replace it.
  static PaymentRepository instance = PaymentRepository();

  QueryStream watchAll() => db.collection(Collections.payments).snapshots();

  QueryStream watchNewestFirst() => db
      .collection(Collections.payments)
      .orderBy('payment_date', descending: true)
      .snapshots();

  /// Admin-editable settings: which methods are on, InstaPay/wallet details.
  DocumentReference<Json> get settings =>
      db.collection(Collections.config).doc('payments');
}
