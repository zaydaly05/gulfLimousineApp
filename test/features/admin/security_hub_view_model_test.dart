import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/booking_repository.dart';
import 'package:gulflimousine_travel/features/admin/models/active_trip.dart';
import 'package:gulflimousine_travel/features/admin/view_models/security_hub_view_model.dart';

void main() {
  test('ActiveTrip reads position (int or double), names and lock state', () {
    final trip = ActiveTrip('b1', const {
      'liveLocation': {'lat': 30, 'lng': 31.5},
      'car_name': 'S-Class',
      'userName': 'Mona',
      'phone': '010',
      'security': {'isImmobilized': true},
    });
    expect(trip.position?.latitude, 30.0);
    expect(trip.position?.longitude, 31.5);
    expect(trip.carName, 'S-Class');
    expect(trip.customerName, 'Mona');
    expect(trip.isImmobilized, isTrue);
    expect(ActiveTrip('b2', const {}).position, isNull);
    expect(ActiveTrip('b2', const {}).isImmobilized, isFalse);
  });

  test('watches trips in progress and flips the engine switch', () async {
    final db = FakeFirebaseFirestore();
    await db.collection('bookings').doc('live').set({
      'tripStatus': 'in_progress',
    });
    await db.collection('bookings').doc('done').set({
      'tripStatus': 'completed',
    });

    final calls = <(String, bool)>[];
    final vm = SecurityHubViewModel(
      repository: BookingRepository(db),
      setImmobilized: ({required bookingId, required immobilized}) async =>
          calls.add((bookingId, immobilized)),
    );
    addTearDown(vm.dispose);
    await pumpEventQueue();
    expect(vm.trips.map((t) => t.id), ['live']);

    await vm.toggleEngine(vm.trips.single);
    expect(calls, [('live', true)]);
  });
}
