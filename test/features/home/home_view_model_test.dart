import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/home/view_models/home_view_model.dart';

void main() {
  HomeViewModel build(Map<String, dynamic>? profile) => HomeViewModel(
    user: () => (uid: 'u1', email: 'a@b.c', displayName: 'From Google'),
    loadProfile: (uid) async => profile,
  );

  test('shows the profile name and photo', () async {
    final vm = build({
      'name': 'Ali',
      'profile_completed': true,
      'profile_image_url': 'https://p',
    });
    expect(await vm.load(), isFalse);
    expect(vm.name, 'Ali');
    expect(vm.email, 'a@b.c');
    expect(vm.photoUrl, 'https://p');
  });

  test('a customer with an unfinished profile must complete it', () async {
    expect(await build({'role': 'user'}).load(), isTrue);
    expect(await build({'role': 'admin'}).load(), isFalse);
  });

  test('no profile yet falls back to the sign-in name', () async {
    final vm = build(null);
    expect(await vm.load(), isFalse);
    expect(vm.name, 'From Google');
    expect(vm.photoUrl, isNull);
  });
}
