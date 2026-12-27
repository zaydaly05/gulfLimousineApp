import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/auth/services/login_service.dart';

void main() {
  group('LoginService.withTrimRetry', () {
    test('uses the password exactly as typed when it works', () async {
      final tried = <String>[];
      final (result, used) = await LoginService.withTrimRetry(' pw ', (
        p,
      ) async {
        tried.add(p);
        return 'ok';
      });
      expect([result, used], ['ok', ' pw ']);
      expect(tried, [' pw ']);
    });

    test('retries trimmed after a wrong-password refusal', () async {
      final tried = <String>[];
      final (_, used) = await LoginService.withTrimRetry(' pw ', (p) async {
        tried.add(p);
        if (p != 'pw') throw FirebaseAuthException(code: 'invalid-credential');
        return 'ok';
      });
      expect(used, 'pw');
      expect(tried, [' pw ', 'pw']);
    });

    test('does not retry other errors', () async {
      var calls = 0;
      await expectLater(
        LoginService.withTrimRetry(' pw ', (p) async {
          calls++;
          throw FirebaseAuthException(code: 'user-disabled');
        }),
        throwsA(isA<FirebaseAuthException>()),
      );
      expect(calls, 1);
    });

    test('does not retry when trimming changes nothing', () async {
      var calls = 0;
      await expectLater(
        LoginService.withTrimRetry('pw', (p) async {
          calls++;
          throw FirebaseAuthException(code: 'wrong-password');
        }),
        throwsA(isA<FirebaseAuthException>()),
      );
      expect(calls, 1);
    });
  });

  group('LoginService.isCancellation', () {
    test('closing the Google pop-up is not a failure', () {
      for (final code in ['popup-closed-by-user', 'cancelled-popup-request']) {
        expect(
          LoginService.isCancellation(FirebaseAuthException(code: code)),
          isTrue,
        );
      }
    });

    test('a blocked pop-up is a failure', () {
      expect(
        LoginService.isCancellation(
          FirebaseAuthException(code: 'popup-blocked'),
        ),
        isFalse,
      );
    });
  });
}
