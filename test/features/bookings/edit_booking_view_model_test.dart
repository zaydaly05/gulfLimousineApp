import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/car_repository.dart';
import 'package:gulflimousine_travel/data/chauffeur_repository.dart';
import 'package:gulflimousine_travel/features/bookings/view_models/edit_booking_view_model.dart';

void main() {
  late FakeFirebaseFirestore db;
  late Map<String, dynamic>? saved;
  late List<String> notified;

  final booking = {
    'userId': 'cust1',
    'customerName': 'Ali',
    'car_id': 'c1',
    'carName': 'S',
    'price_per_day': 100,
    'status': 'confirmed',
    'tripStatus': 'weird',
    'pickupDate': Timestamp.fromDate(DateTime(2027, 1, 1)),
    'returnDate': Timestamp.fromDate(DateTime(2027, 1, 3)),
    'days': 9,
    'total_amount': 777,
    'security': {'isImmobilized': true},
  };

  EditBookingViewModel build() => EditBookingViewModel(
    'b1',
    booking,
    cars: CarRepository(db),
    chauffeurs: ChauffeurRepository(db),
    update: (id, fields) async => saved = fields,
    notifyAssigned: ({
      required userId,
      required bookingId,
      required chauffeurName,
    }) async => notified.add('assigned $userId $chauffeurName'),
    notifyStatus: ({
      required userId,
      required bookingId,
      required tripStatus,
    }) async => notified.add('status $userId $tripStatus'),
    setImmobilized: ({required bookingId, required immobilized}) async {},
  );

  setUp(() async {
    db = FakeFirebaseFirestore();
    saved = null;
    notified = [];
    await db.collection('cars').doc('c2').set({
      'name': 'X5',
      'brand': 'BMW',
      'price_per_day': 200,
    });
    await db.collection('chauffeurs').doc('d1').set({
      'name': 'Omar',
      'phone': '011',
      'active': true,
    });
  });

  test('starts from the booking; unknown statuses become pending', () {
    final vm = build();
    addTearDown(vm.dispose);
    expect(vm.status, 'confirmed');
    expect(vm.tripStatus, 'pending');
    expect(vm.immobilized, isTrue);
    expect(vm.carName, 'S');
  });

  test('keeps the stored price until the car or dates change', () async {
    final vm = build();
    addTearDown(vm.dispose);
    await pumpEventQueue();
    expect(vm.days, 9);
    expect(vm.total, 777);
    vm.selectCar('c2');
    expect(vm.total, 200 * vm.days);
    expect(vm.days, isNot(9));
  });

  test(
    'assigning a chauffeur moves a pending trip to assigned and notifies',
    () async {
      final vm = build();
      addTearDown(vm.dispose);
      await pumpEventQueue();
      vm.selectChauffeur('d1');
      expect(vm.tripStatus, 'assigned');
      await vm.save(name: ' Ali B ', email: '', phone: '');
      expect(saved!['customerName'], 'Ali B');
      expect(saved!['chauffeurId'], 'd1');
      expect(saved!['chauffeurPhone'], '011');
      expect(notified, ['assigned cust1 Omar']);
    },
  );

  test('removing the chauffeur deletes the id and resets assigned', () async {
    final vm = build();
    addTearDown(vm.dispose);
    await pumpEventQueue();
    vm
      ..selectChauffeur('d1')
      ..selectChauffeur(null);
    expect(vm.tripStatus, 'pending');
    await vm.save(name: 'Ali', email: '', phone: '');
    expect(saved!['chauffeurId'], FieldValue.delete());
    expect(notified, isEmpty);
  });

  test('a trip status change notifies the customer', () async {
    final vm = build()..tripStatus = 'en_route';
    addTearDown(vm.dispose);
    await vm.save(name: 'Ali', email: '', phone: '');
    expect(notified, ['status cust1 en_route']);
  });

  test('a return before pickup is refused', () {
    final vm = build()..returnDate = DateTime(2026);
    addTearDown(vm.dispose);
    expect(vm.problem(), isNotNull);
  });
}
