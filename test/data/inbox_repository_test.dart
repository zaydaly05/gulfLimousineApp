import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/inbox_repository.dart';
import 'package:gulflimousine_travel/core/errors/best_effort.dart';

void main() {
  late FakeFirebaseFirestore db;
  setUp(() => db = FakeFirebaseFirestore());

  test('notifyUser writes an unread note into the user inbox', () async {
    await InboxRepository(db).notifyUser(
      userId: 'u1',
      title: 'Trip update',
      body: 'Your trip is now in progress.',
      type: 'trip_in_progress',
      bookingId: 'b1',
      i18n: {'titleKey': 'nTripUpdate'},
    );
    final notes = await db
        .collection('users')
        .doc('u1')
        .collection('notifications')
        .get();
    expect(notes.docs, hasLength(1));
    final note = notes.docs.single.data();
    expect(note['title'], 'Trip update');
    expect(note['type'], 'trip_in_progress');
    expect(note['bookingId'], 'b1');
    expect(note['i18n'], {'titleKey': 'nTripUpdate'});
    expect(note['read'], isFalse);
    expect(note.containsKey('createdAt'), isTrue);
  });

  test('notifyUser leaves out bookingId and i18n when not given', () async {
    await InboxRepository(db)
        .notifyUser(userId: 'u1', title: 't', body: 'b', type: 'x');
    final note = (await db.collection('users/u1/notifications').get())
        .docs
        .single
        .data();
    expect(note.containsKey('bookingId'), isFalse);
    expect(note.containsKey('i18n'), isFalse);
  });

  test('notifyAdmins writes into the shared admin_alerts collection', () async {
    await InboxRepository(db).notifyAdmins(
      title: 'Pickup km recorded',
      body: 'S-Class pickup at 1200 km',
      type: 'odometer_start',
      bookingId: 'b1',
    );
    final alerts = await db.collection('admin_alerts').get();
    expect(alerts.docs.single.data()['type'], 'odometer_start');
    expect(alerts.docs.single.data()['read'], isFalse);
  });

  test('bestEffort swallows a failed write', () async {
    await bestEffort(Future<void>.error(StateError('rules said no')));
  });
}
