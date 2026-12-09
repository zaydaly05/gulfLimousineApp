import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/user_repository.dart';
import 'package:gulflimousine_travel/features/admin/models/app_user.dart';
import 'package:gulflimousine_travel/features/admin/view_models/manage_users_view_model.dart';

void main() {
  group('AppUser', () {
    test('name falls back to the email name, then a placeholder', () {
      expect(AppUser('u', const {'name': ' Mona '}).name, 'Mona');
      expect(AppUser('u', const {'email': 'ali@x.com'}).name, 'ali');
      expect(AppUser('u', const {}).name, isNotEmpty);
    });

    test('phone reads either field; provider detects Google', () {
      expect(AppUser('u', const {'phone': '010'}).phone, '010');
      expect(AppUser('u', const {'phone_number': '011'}).phone, '011');
      expect(AppUser('u', const {'auth_provider': 'google'}).isGoogle, isTrue);
      // Google sign-ups used to write createdAt, email sign-ups created_at.
      expect(AppUser('u', {'createdAt': Timestamp.now()}).isGoogle, isTrue);
      expect(AppUser('u', {'created_at': Timestamp.now()}).isGoogle, isFalse);
    });
  });

  test('lists users newest first, undated last, and deletes', () async {
    final db = FakeFirebaseFirestore();
    await db.collection('users').doc('a').set({
      'created_at': Timestamp.fromDate(DateTime(2026, 1, 1)),
    });
    await db.collection('users').doc('b').set({
      'createdAt': Timestamp.fromDate(DateTime(2026, 2, 1)),
    });
    await db.collection('users').doc('c').set({'name': 'No date'});

    final deleted = <String>[];
    final vm = ManageUsersViewModel(
      repository: UserRepository(db),
      delete: (id) async => deleted.add(id),
    );
    addTearDown(vm.dispose);
    await pumpEventQueue();
    expect(vm.users.map((u) => u.id), ['b', 'a', 'c']);

    await vm.deleteUser('a');
    expect(deleted, ['a']);
  });
}
