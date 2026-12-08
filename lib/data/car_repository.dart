import 'collections.dart';
import 'firestore_repository.dart';

/// The fleet: every car model the company rents out.
class CarRepository extends FirestoreRepository {
  CarRepository([super.db]);

  /// The app-wide repository; tests may replace it.
  static CarRepository instance = CarRepository();

  QueryStream watchAll() => db.collection(Collections.cars).snapshots();

  QueryStream watchAvailable() => db
      .collection(Collections.cars)
      .where('available', isEqualTo: true)
      .snapshots();

  Future<void> add(Json car) => db.collection(Collections.cars).add(car);

  Future<void> update(String id, Json changes) =>
      db.collection(Collections.cars).doc(id).update(changes);

  Future<void> delete(String id) =>
      db.collection(Collections.cars).doc(id).delete();
}
