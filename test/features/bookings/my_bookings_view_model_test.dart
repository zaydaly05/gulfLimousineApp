import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/booking_repository.dart';
import 'package:gulflimousine_travel/features/bookings/view_models/my_bookings_view_model.dart';

void main() {
  test("shows the user's bookings, newest first", () async {
    final db = FakeFirebaseFirestore();
    Future<void> add(String id, String uid, int day) =>
        db.collection('bookings').doc(id).set({
          'userId': uid,
          'createdAt': Timestamp.fromDate(DateTime(2026, 1, day)),
        });
    await add('old', 'u1', 1);
    await add('new', 'u1', 5);
    await add('other', 'u2', 9);

    final vm = MyBookingsViewModel(
      uid: 'u1',
      email: 'a@b.c',
      repository: BookingRepository(db),
    );
    addTearDown(vm.dispose);
    await pumpEventQueue();
    expect(vm.bookings.map((b) => b.id), ['new', 'old']);
  });

  test('signed out shows an empty list instead of loading forever', () async {
    final vm = MyBookingsViewModel(
      uid: null,
      email: null,
      repository: BookingRepository(FakeFirebaseFirestore()),
    );
    addTearDown(vm.dispose);
    await pumpEventQueue();
    expect(vm.isLoading, isFalse);
    expect(vm.bookings, isEmpty);
  });
}
