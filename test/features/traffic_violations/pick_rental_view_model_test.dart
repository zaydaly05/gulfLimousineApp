import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/traffic_violations/services/traffic_violation_service.dart';
import 'package:gulflimousine_travel/features/traffic_violations/view_models/pick_rental_view_model.dart';

void main() {
  late FakeFirebaseFirestore db;
  late PickRentalViewModel vm;

  setUp(() async {
    db = FakeFirebaseFirestore();
    await db.collection('bookings').doc('old').set({
      'userName': 'Ali',
      'car_name': 'S-Class',
      'createdAt': Timestamp.fromDate(DateTime(2026)),
    });
    await db.collection('bookings').doc('new').set({
      'userName': 'Mona',
      'car_name': 'G-Class',
      'createdAt': Timestamp.fromDate(DateTime(2027)),
    });
    await db.collection('gifts').doc('g').set({
      'recipientName': 'Omar',
      'car_name': 'X5',
    });
    vm = PickRentalViewModel(
      rentalsFor: (source) => db
          .collection(
            source == TrafficViolationService.sourceGift ? 'gifts' : 'bookings',
          )
          .snapshots(),
    );
    await pumpEventQueue();
  });
  tearDown(() => vm.dispose());

  test('lists bookings newest first, labelled by customer and car', () {
    expect(vm.isLoading, isFalse);
    expect(vm.rentals.map((d) => d.id), ['new', 'old']);
    expect(vm.labelOf(vm.rentals.first), contains('G-Class'));
    expect(vm.picked, isNull);
  });

  test('picking a rental gives the result to return', () {
    vm.select('old');
    final picked = vm.picked!;
    expect(picked.sourceType, TrafficViolationService.sourceBooking);
    expect(picked.rentalId, 'old');
    expect(picked.rentalData['userName'], 'Ali');
  });

  test('switching to gifts clears the pick and lists gifts', () async {
    vm.select('old');
    vm.sourceType = TrafficViolationService.sourceGift;
    expect(vm.selectedId, isNull);
    await pumpEventQueue();
    expect(vm.rentals.map((d) => d.id), ['g']);
    expect(vm.labelOf(vm.rentals.first), 'Omar · X5');
  });
}
