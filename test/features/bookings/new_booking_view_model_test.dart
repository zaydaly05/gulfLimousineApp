import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/car_repository.dart';
import 'package:gulflimousine_travel/features/bookings/view_models/new_booking_view_model.dart';

void main() {
  late FakeFirebaseFirestore db;
  late List<Map<String, dynamic>> created;
  late NewBookingViewModel vm;

  setUp(() async {
    db = FakeFirebaseFirestore();
    await db.collection('cars').doc('c1').set({
      'name': 'S-Class',
      'brand': 'Mercedes',
      'price_per_day': 100,
    });
    created = [];
    vm = NewBookingViewModel(
      repository: CarRepository(db),
      create: (booking) async => created.add(booking),
    );
    await pumpEventQueue();
  });
  tearDown(() => vm.dispose());

  test('lists the fleet', () {
    expect(vm.cars.single.id, 'c1');
  });

  test('needs a car and both dates', () {
    expect(vm.problem(), isNotNull);
    vm.selectCar('c1');
    expect(vm.problem(), isNotNull);
    vm.pickupDate = DateTime(2027, 1, 1);
    vm.returnDate = DateTime(2027, 1, 3);
    expect(vm.problem(), isNull);
  });

  test('moving pickup past the return date moves the return date', () {
    vm.returnDate = DateTime(2027, 1, 2);
    vm.pickupDate = DateTime(2027, 1, 5);
    expect(vm.returnDate, DateTime(2027, 1, 6));
  });

  test('prices the stay and creates the booking', () async {
    vm
      ..selectCar('c1')
      ..status = 'confirmed'
      ..pickupDate = DateTime(2027, 1, 1)
      ..returnDate = DateTime(2027, 1, 3);
    expect(vm.days, greaterThan(0));
    expect(vm.total, 100 * vm.days);
    await vm.create(name: ' Ali ', email: ' a@b.c ', phone: ' 1 ');
    final b = created.single;
    expect(b['customerName'], 'Ali');
    expect(b['user_email'], 'a@b.c');
    expect(b['car_id'], 'c1');
    expect(b['car_name'], 'S-Class');
    expect(b['brand'], 'Mercedes');
    expect(b['status'], 'confirmed');
    expect(b['total_amount'], vm.total);
    expect(b['payment_method'], 'admin');
  });
}
