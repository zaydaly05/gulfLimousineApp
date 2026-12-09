import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/profile/view_models/account_security_view_model.dart';

void main() {
  test('sends a reset link to the signed-in email', () async {
    final sent = <String>[];
    final vm = AccountSecurityViewModel(
      email: () => 'm@x.com',
      sendPasswordReset: (email) async => sent.add(email),
    );
    addTearDown(vm.dispose);
    expect(await vm.sendPasswordReset(), 'm@x.com');
    expect(sent, ['m@x.com']);
  });

  test('with no email there is nothing to reset', () async {
    final vm = AccountSecurityViewModel(
      email: () => null,
      sendPasswordReset: (_) async => fail('should not send'),
    );
    addTearDown(vm.dispose);
    expect(await vm.sendPasswordReset(), isNull);
  });

  test('deleting re-checks the password first, once at a time', () async {
    final calls = <String>[];
    final vm = AccountSecurityViewModel(
      usesPassword: () => true,
      reauthenticate: ({String? password}) async =>
          calls.add('reauth:$password'),
      deleteAccount: () async => calls.add('delete'),
    );
    addTearDown(vm.dispose);
    expect(vm.needsPassword, isTrue);

    final first = vm.deleteAccount('secret');
    expect(vm.isBusy, isTrue);
    expect(await vm.deleteAccount('again'), isFalse);
    expect(await first, isTrue);
    expect(calls, ['reauth:secret', 'delete']);
    expect(vm.isBusy, isFalse);
  });

  test('a failed re-check does not delete and rethrows', () async {
    var deleted = false;
    final vm = AccountSecurityViewModel(
      usesPassword: () => true,
      reauthenticate: ({String? password}) async => throw StateError('wrong'),
      deleteAccount: () async => deleted = true,
    );
    addTearDown(vm.dispose);
    await expectLater(vm.deleteAccount('bad'), throwsStateError);
    expect(deleted, isFalse);
    expect(vm.isBusy, isFalse);
  });
}
