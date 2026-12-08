import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/booking_repository.dart';
import 'package:gulflimousine_travel/data/car_repository.dart';
import 'package:gulflimousine_travel/data/chauffeur_repository.dart';
import 'package:gulflimousine_travel/data/payment_repository.dart';
import 'package:gulflimousine_travel/data/review_repository.dart';
import 'package:gulflimousine_travel/data/user_repository.dart';

/// The repositories are the app's only door to Firestore, so each query
/// here is the exact one the screens used to build inline.
void main() {
  late FakeFirebaseFirestore db;
  setUp(() => db = FakeFirebaseFirestore());

  Future<List<String>> ids(Stream<dynamic> stream) async {
    final snap = await stream.first;
    return [for (final d in snap.docs) d.id as String];
  }

  group('CarRepository', () {
    test('add, update, watchAvailable and delete', () async {
      final cars = CarRepository(db);
      await cars.add({'name': 'S-Class', 'available': true});
      await cars.add({'name': 'G-Class', 'available': false});
      expect(await ids(cars.watchAll()), hasLength(2));

      final gClass = (await db.collection('cars').get()).docs.firstWhere(
        (d) => d['name'] == 'G-Class',
      );
      await cars.update(gClass.id, {'available': true});
      expect(await ids(cars.watchAvailable()), hasLength(2));

      await cars.delete(gClass.id);
      expect(await ids(cars.watchAll()), hasLength(1));
    });
  });

  group('ChauffeurRepository', () {
    test('watchActive only lists active chauffeurs', () async {
      final chauffeurs = ChauffeurRepository(db);
      await chauffeurs.add({'name': 'Omar', 'active': true});
      await chauffeurs.add({'name': 'Ali', 'active': false});
      final active = await chauffeurs.watchActive().first;
      expect([for (final d in active.docs) d['name']], ['Omar']);
    });
  });

  group('BookingRepository', () {
    setUp(() async {
      final bookings = db.collection('bookings');
      await bookings.doc('b1').set({
        'userId': 'u1',
        'createdAt': 1,
        'tripStatus': 'completed',
      });
      await bookings.doc('b2').set({
        'userId': 'u1',
        'createdAt': 3,
        'tripStatus': 'in_progress',
      });
      await bookings.doc('b3').set({
        'user_email': 'old@example.com',
        'createdAt': 2,
      });
    });

    test('watchNewest orders by createdAt and limits', () async {
      final repo = BookingRepository(db);
      expect(await ids(repo.watchNewest(limit: 2)), ['b2', 'b3']);
    });

    test('per-user, per-email and active-trip queries', () async {
      final repo = BookingRepository(db);
      expect(await ids(repo.watchForUser('u1')), unorderedEquals(['b1', 'b2']));
      expect(await ids(repo.watchForEmail('old@example.com')), ['b3']);
      expect(await ids(repo.watchActiveTrips()), ['b2']);
      expect((await repo.watchOne('b3').first).data()?['createdAt'], 2);
    });
  });

  group('UserRepository', () {
    test('profile and newest-first notifications', () async {
      final users = UserRepository(db);
      await db.collection('users').doc('u1').set({'name': 'Zayd'});
      for (var i = 1; i <= 3; i++) {
        await users.inbox('u1').doc('n$i').set({'createdAt': i});
      }
      expect((await users.getProfile('u1')).data()?['name'], 'Zayd');
      expect(await ids(users.watchNotifications('u1', limit: 2)), ['n3', 'n2']);
      expect(
        await ids(users.watchNotificationsUnordered('u1', limit: 50)),
        hasLength(3),
      );
    });
  });

  group('ReviewRepository and PaymentRepository', () {
    test('newest-first orderings and the settings document', () async {
      await db.collection('reviews').doc('r1').set({'createdAt': 1});
      await db.collection('reviews').doc('r2').set({'createdAt': 2});
      await db.collection('payments').doc('p1').set({'payment_date': 1});
      await db.collection('payments').doc('p2').set({'payment_date': 2});

      expect(await ids(ReviewRepository(db).watchNewestFirst()), ['r2', 'r1']);
      expect(await ids(PaymentRepository(db).watchNewestFirst()), ['p2', 'p1']);
      expect(await ids(PaymentRepository(db).watchNewestFirst(limit: 1)), [
        'p2',
      ]);
      expect(PaymentRepository(db).settings.path, 'config/payments');
    });
  });
}
