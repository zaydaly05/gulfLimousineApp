import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/auth/services/auth_navigation.dart';
import 'package:gulflimousine_travel/features/auth/views/login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A signed-in screen with a Logout button wired to AuthNavigation.signOut.
class _Home extends StatelessWidget {
  const _Home();
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => AuthNavigation.signOut(context),
        child: const Text('Logout'),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  late Completer<void> teardown;
  late int sessionsEnded;

  setUp(() {
    teardown = Completer<void>();
    sessionsEnded = 0;
    AuthNavigation.teardown = () => teardown.future;
    AuthNavigation.endSession = () async => sessionsEnded++;
  });

  tearDown(AuthNavigation.resetForTesting);

  testWidgets('logout shows a signing-out indicator straight away', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: _Home()));
    await tester.tap(find.text('Logout'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byKey(AuthNavigation.signingOutKey), findsOneWidget);
    teardown.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('a second logout tap while signing out is ignored', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: _Home()));
    final context = tester.element(find.byType(_Home));
    unawaited(AuthNavigation.signOut(context));
    unawaited(AuthNavigation.signOut(context));
    await tester.pump();
    teardown.complete();
    await tester.pumpAndSettle();
    expect(sessionsEnded, 1);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('logout finishes even if the cleanup hangs', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: _Home()));
    await tester.tap(find.text('Logout'));
    await tester.pump();
    // The teardown never completes.
    await tester.pump(AuthNavigation.teardownLimit);
    await tester.pumpAndSettle();
    expect(sessionsEnded, 1);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byKey(AuthNavigation.signingOutKey), findsNothing);
  });

  testWidgets('after logout the login screen does not pop up the fingerprint', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: _Home()));
    await tester.tap(find.text('Logout'));
    await tester.pump();
    teardown.complete();
    await tester.pumpAndSettle();
    final login = tester.widget<LoginScreen>(find.byType(LoginScreen));
    expect(login.autoPromptBiometrics, isFalse);
  });
}
