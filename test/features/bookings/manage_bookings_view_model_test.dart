import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/booking_repository.dart';
import 'package:gulflimousine_travel/features/bookings/view_models/manage_bookings_view_model.dart';

void main() {
  late FakeFirebaseFirestore db;
  setUp(() async {
    db = FakeFirebaseFirestore();
    for (var day = 1; day <= 5; day++) {
      await db.collection('bookings').doc('b$day').set({
        'createdAt': Timestamp.fromDate(DateTime(2026, 1, day)),
      });
    }
  });

  ManageBookingsViewModel build({Future<void> Function(String)? delete}) =>
      ManageBookingsViewModel(
        repository: BookingRepository(db),
        pageSize: 2,
        delete: delete,
      );

  test('shows the newest bookings first, one page at a time', () async {
    final vm = build();
    addTearDown(vm.dispose);
    await pumpEventQueue();
    expect(vm.items.map((b) => b.id), ['b5', 'b4']);

    vm.loadMore();
    await pumpEventQueue();
    expect(vm.items.map((b) => b.id), ['b5', 'b4', 'b3', 'b2']);
  });

  test('deleteBooking goes through the given action', () async {
    final deleted = <String>[];
    final vm = build(delete: (id) async => deleted.add(id));
    addTearDown(vm.dispose);
    await vm.deleteBooking('b3');
    expect(deleted, ['b3']);
  });
}
