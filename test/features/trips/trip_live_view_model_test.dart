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
}
