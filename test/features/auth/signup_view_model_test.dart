import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/auth/view_models/signup_view_model.dart';

void main() {
  test('creates the account, then the profile, with trimmed fields', () async {
    final calls = <String>[];
    final vm = SignUpViewModel(
      signUp: (email, password) async {
        calls.add('auth $email $password');
        return 'uid1';
      },
      createProfile: ({required uid, required name, required email}) async =>
          calls.add('profile $uid $name $email'),
    );
    await vm.signUp(name: ' Mona ', email: ' m@x.com ', password: ' pw ');
    // The password is used as typed: spaces may be part of it.
    expect(calls, ['auth m@x.com  pw ', 'profile uid1 Mona m@x.com']);
  });
}
