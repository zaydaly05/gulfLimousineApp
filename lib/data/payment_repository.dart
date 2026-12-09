import 'package:cloud_firestore/cloud_firestore.dart';

import 'collections.dart';
import 'firestore_repository.dart';

/// Recorded payments and the payment-method settings.
class PaymentRepository extends FirestoreRepository {
  PaymentRepository([super.db]);

  /// The app-wide repository; tests may replace it.
  static PaymentRepository instance = PaymentRepository();

  QueryStream watchAll() => db.collection(Collections.payments).snapshots();

  /// Payments newest first; only the newest [limit] when given.
  QueryStream watchNewestFirst({int? limit}) {
    final query = db
        .collection(Collections.payments)
        .orderBy('payment_date', descending: true);
    return (limit == null ? query : query.limit(limit)).snapshots();
  }

  /// Admin-editable settings: which methods are on, InstaPay/wallet details.
  DocumentReference<Json> get settings =>
      db.collection(Collections.config).doc('payments');

  Future<Json> loadSettings() async => (await settings.get()).data() ?? {};

  /// Merges [changes] into the settings.
  Future<void> saveSettings(Json changes) =>
      settings.set(changes, SetOptions(merge: true));
}
