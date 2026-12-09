import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/auth/view_models/login_view_model.dart';

class FakeBackend implements LoginBackend {
  bool hardware = true;
  bool canDirect = false;
  bool enabled = false;
  bool stored = false;
  bool authOk = true;
  final calls = <String>[];

  @override
  Future<bool> isHardwareAvailable() async => hardware;
  @override
  Future<bool> canLoginWithBiometrics() async => canDirect;
  @override
  Future<String> methodLabel() async => 'Face ID';
  @override
  Future<(String, String)> signInWithPassword(String e, String p) async {
    calls.add('password $e');
    return ('uid1', p.trim());
  }

  @override
  Future<bool> isEnabledForUid(String uid) async => enabled;
  @override
  Future<void> rememberEmailLogin(String e, String p) async =>
      calls.add('remember $e $p');
  @override
  Future<void> setEnabledForUid(String uid, bool on) async =>
      calls.add('enable $uid $on');
  @override
  Future<void> signInWithGoogle() async => calls.add('google');
  @override
  Future<bool> hasStoredPassword() async => stored;
  @override
  Future<void> loginWithBiometrics() async => calls.add('biometric');
  @override
  Future<bool> authenticate(String reason) async {
    calls.add('auth');
    return authOk;
  }
}

void main() {
  late FakeBackend backend;
  late LoginViewModel vm;
  setUp(() {
    backend = FakeBackend();
    vm = LoginViewModel(backend: backend, initialLabel: 'Fingerprint');
  });

  test(
    'prepare reads hardware and label, and says whether to auto-prompt',
    () async {
      backend.canDirect = true;
      expect(vm.biometricLabel, 'Fingerprint');
      expect(await vm.prepare(), isTrue);
      expect(vm.biometricsAvailable, isTrue);
      expect(vm.biometricLabel, 'Face ID');
    },
  );

  test(
    'password login refreshes saved credentials only when enabled',
    () async {
      expect(await vm.signInWithPassword('a@b.c', ' pw'), 'pw');
      expect(backend.calls, ['password a@b.c']);
      backend.enabled = true;
      await vm.signInWithPassword('a@b.c', 'pw');
      expect(backend.calls.last, 'remember a@b.c pw');
    },
  );

  test('biometric login uses saved credentials when there are some', () async {
    backend.stored = true;
    expect(await vm.biometricLogin('', ''), BiometricOutcome.loggedIn);
    expect(backend.calls, ['biometric']);
  });

  test(
    'biometric login with typed details saves them and turns it on',
    () async {
      expect(await vm.biometricLogin('a@b.c', 'pw'), BiometricOutcome.loggedIn);
      expect(backend.calls, [
        'auth',
        'password a@b.c',
        'remember a@b.c pw',
        'enable uid1 true',
      ]);
    },
  );

  test('a refused prompt with typed details does not sign in', () async {
    backend.authOk = false;
    expect(await vm.biometricLogin('a@b.c', 'pw'), BiometricOutcome.failed);
    expect(backend.calls, ['auth']);
  });

  test('with nothing saved or typed it only verifies the person', () async {
    expect(await vm.biometricLogin('', ''), BiometricOutcome.verifiedOnly);
    backend.authOk = false;
    expect(await vm.biometricLogin('', ''), BiometricOutcome.cancelled);
  });

  test('is busy while signing in', () async {
    final pending = vm.signInWithGoogle();
    expect(vm.isBusy, isTrue);
    await pending;
    expect(vm.isBusy, isFalse);
  });
}
