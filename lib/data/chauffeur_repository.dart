import 'collections.dart';
import 'firestore_repository.dart';

/// Chauffeurs that admins can assign to bookings.
class ChauffeurRepository extends FirestoreRepository {
  ChauffeurRepository([super.db]);

  /// The app-wide repository; tests may replace it.
  static ChauffeurRepository instance = ChauffeurRepository();

  QueryStream watchAll() => db.collection(Collections.chauffeurs).snapshots();

  QueryStream watchActive() => db
      .collection(Collections.chauffeurs)
      .where('active', isEqualTo: true)
      .snapshots();

  Future<void> add(Json chauffeur) =>
      db.collection(Collections.chauffeurs).add(chauffeur);

  Future<void> update(String id, Json changes) =>
      db.collection(Collections.chauffeurs).doc(id).update(changes);

  Future<void> delete(String id) =>
      db.collection(Collections.chauffeurs).doc(id).delete();
}
