import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/booking_repository.dart';
import 'package:gulflimousine_travel/features/trips/view_models/trip_live_view_model.dart';

void main() {
  test('starts from the data in hand, then follows the live booking', () async {
    final db = FakeFirebaseFirestore();
    await db.collection('bookings').doc('b1').set({
      'tripStatus': 'in_progress',
      'liveLocation': {'lat': 30.1, 'lng': 31.2},
    });

    final vm = TripLiveViewModel(
      bookingId: 'b1',
      initial: const {'tripStatus': 'assigned'},
      repository: BookingRepository(db),
    );
    addTearDown(vm.dispose);
    expect(vm.tripStatus, 'assigned');
    expect(vm.liveLocation.isValid, isFalse);

    await pumpEventQueue();
    expect(vm.tripStatus, 'in_progress');
    expect(vm.liveLocation.isValid, isTrue);
    expect(vm.liveLocation.lat, 30.1);
  });

  test(
    'each simulated step moves the car a quarter of the way to pickup',
    () async {
      final moves = <(double, double)>[];
      final db = FakeFirebaseFirestore();
      await db.collection('bookings').doc('b1').set({
        'pickupLocation': {'lat': 30.0, 'lng': 31.0, 'address': 'P'},
        'liveLocation': {'lat': 30.4, 'lng': 31.4},
      });
      final vm = TripLiveViewModel(
        bookingId: 'b1',
        initial: const {},
        repository: BookingRepository(db),
        updateLocation:
            ({required bookingId, required lat, required lng}) async {
              moves.add((lat, lng));
              await db.collection('bookings').doc(bookingId).update({
                'liveLocation': {'lat': lat, 'lng': lng},
              });
            },
      );
      addTearDown(vm.dispose);
      await pumpEventQueue();

      await vm.stepTowardPickup();
      await pumpEventQueue();
      await vm.stepTowardPickup();
      expect(moves[0].$1, closeTo(30.3, 1e-9));
      // The second step starts from where the first one left the car.
      expect(moves[1].$1, closeTo(30.225, 1e-9));
    },
  );
}
