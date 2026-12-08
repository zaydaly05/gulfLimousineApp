import 'collections.dart';
import 'firestore_repository.dart';

/// Read-side queries over bookings. Business rules for creating, paying
/// and changing bookings live in BookingService.
class BookingRepository extends FirestoreRepository {
  BookingRepository([super.db]);

  /// The app-wide repository; tests may replace it.
  static BookingRepository instance = BookingRepository();

  QueryStream watchAll() => db.collection(Collections.bookings).snapshots();

  QueryStream watchNewest({required int limit}) => db
      .collection(Collections.bookings)
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots();

  DocStream watchOne(String id) =>
      db.collection(Collections.bookings).doc(id).snapshots();

  /// Trips that are on the road right now.
  QueryStream watchActiveTrips() => db
      .collection(Collections.bookings)
      .where('tripStatus', isEqualTo: 'in_progress')
      .snapshots();

  QueryStream watchForUser(String userId) => db
      .collection(Collections.bookings)
      .where('userId', isEqualTo: userId)
      .snapshots();

  /// Older bookings stored only the customer's email, not their uid.
  QueryStream watchForEmail(String email) => db
      .collection(Collections.bookings)
      .where('user_email', isEqualTo: email)
      .snapshots();
}
