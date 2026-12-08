import 'collections.dart';
import 'firestore_repository.dart';

/// Customer reviews, for the admin moderation screen.
class ReviewRepository extends FirestoreRepository {
  ReviewRepository([super.db]);

  /// The app-wide repository; tests may replace it.
  static ReviewRepository instance = ReviewRepository();

  QueryStream watchNewestFirst() => db
      .collection(Collections.reviews)
      .orderBy('createdAt', descending: true)
      .snapshots();

  /// Fallback for when the ordered query fails.
  QueryStream watchUnordered() =>
      db.collection(Collections.reviews).snapshots();

  Future<void> delete(String id) =>
      db.collection(Collections.reviews).doc(id).delete();
}
