import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/admin/view_models/add_user_view_model.dart';
import 'package:gulflimousine_travel/features/admin/view_models/edit_user_view_model.dart';

void main() {
  test(
    'add user creates the account, then the profile with the role',
    () async {
      final calls = <String>[];
      final vm = AddUserViewModel(
        createAccount: (email) async {
          calls.add('account $email');
          return 'uid1';
        },
        createProfile: ({
          required uid,
          required name,
          required email,
          required phone,
          required role,
        }) async => calls.add('profile $uid $name $email $phone $role'),
      );
      vm.role = 'admin';
      await vm.create(name: ' Mona ', email: ' m@x.com ', phone: ' 010 ');
      expect(calls, ['account m@x.com', 'profile uid1 Mona m@x.com 010 admin']);
    },
  );

  test('edit user keeps a known role and writes both phone keys', () async {
    Map<String, dynamic>? saved;
    final vm = EditUserViewModel(
      userId: 'u1',
      data: const {'role': 'Admin', 'phone': '010'},
      update: (id, fields) async => saved = {'id': id, ...fields},
    );
    expect(vm.role, 'admin');
    expect(vm.initialPhone, '010');
    await vm.save(name: 'Mona', email: 'm@x.com', phone: ' 011 ');
    expect(saved, {
      'id': 'u1',
      'name': 'Mona',
      'email': 'm@x.com',
      'role': 'admin',
      'phone': '011',
      'phone_number': '011',
    });
  });

  test('edit user falls back to user for an unknown role', () {
    final vm = EditUserViewModel(
      userId: 'u',
      data: const {'role': 'superuser'},
      update: (_, _) async {},
    );
    expect(vm.role, 'user');
  });
}
