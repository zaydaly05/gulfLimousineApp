import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/user_repository.dart';
import 'package:gulflimousine_travel/features/notifications/view_models/notifications_view_model.dart';

void main() {
  test('shows the inbox newest first and marks one read', () async {
    final db = FakeFirebaseFirestore();
    final inbox = db.collection('users').doc('u1').collection('notifications');
    await inbox.doc('n1').set({'createdAt': 1, 'title': 'Old', 'body': 'b'});
    await inbox.doc('n2').set({'createdAt': 2, 'title': 'New', 'read': true});

    final vm = NotificationsViewModel(
      uid: 'u1',
      repository: UserRepository(db),
    );
    addTearDown(vm.dispose);
    await pumpEventQueue();
    expect(vm.items.map((n) => n.id), ['n2', 'n1']);
    expect(vm.items.first.read, isTrue);
    expect(vm.items.last.read, isFalse);
    expect(vm.items.last.title, 'Old');

    await vm.markRead('n1');
    expect((await inbox.doc('n1').get()).data()!['read'], isTrue);
  });
}
