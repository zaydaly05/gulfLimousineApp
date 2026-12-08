import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/utils/email.dart';
import 'package:gulflimousine_travel/features/auth/view_models/forgot_password_view_model.dart';

void main() {
  test('sends the link to the trimmed email and remembers where', () async {
    final sent = <String>[];
    final vm = ForgotPasswordViewModel(sendReset: (e) async => sent.add(e));
    await vm.send('  mona@x.com ');
    expect(sent, ['mona@x.com']);
    expect(vm.sentTo, 'mona@x.com');
  });

  test('a failure leaves the form showing and rethrows', () async {
    final vm = ForgotPasswordViewModel(
      sendReset: (_) async => throw StateError('no'),
    );
    await expectLater(vm.send('a@b.c'), throwsStateError);
    expect(vm.sentTo, isNull);
    expect(vm.isBusy, isFalse);
  });

  test('validates email shape', () {
    expect(isValidEmail(' a@b.co '), isTrue);
    expect(isValidEmail('a@b'), isFalse);
  });
}
