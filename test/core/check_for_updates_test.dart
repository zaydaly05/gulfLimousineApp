import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/services/app_update_service.dart';
import 'package:gulflimousine_travel/core/widgets/check_for_updates.dart';

class _FakeService extends AppUpdateService {
  _FakeService({
    this.supportedFlag = true,
    this.version = const AppVersion('1.0.6', 108),
  }) : super(supported: supportedFlag);
  final bool supportedFlag;
  final AppVersion? version;
  // Created on first use, inside the test's fake-async zone.
  late final Completer<UpdateOutcome> result = Completer<UpdateOutcome>();
  int calls = 0;
  String? lastFailedMessage;

  @override
  Future<UpdateOutcome> checkAndUpdate({String? failedMessage}) {
    lastFailedMessage = failedMessage;
    calls++;
    return result.future;
  }

  @override
  Future<AppVersion?> currentVersion() async => version;
}

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(
    appBar: AppBar(actions: [if (child is CheckForUpdatesButton) child]),
    body: child is CheckForUpdatesButton ? const SizedBox() : child,
  ),
);

void main() {
  late _FakeService service;
  setUp(() => service = _FakeService());

  testWidgets('tile shows the current version', (tester) async {
    await tester.pumpWidget(_host(CheckForUpdatesTile(service: service)));
    await tester.pumpAndSettle();
    expect(find.text('Check for updates'), findsOneWidget);
    expect(find.text('Version 1.0.6 · 108'), findsOneWidget);
  });

  testWidgets('tapping shows a spinner and a second tap is ignored', (
    tester,
  ) async {
    await tester.pumpWidget(_host(CheckForUpdatesTile(service: service)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check for updates'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Check for updates'));
    await tester.pump();
    expect(service.calls, 1);
    service.result.complete(UpdateOutcome.cancelled);
    await tester.pumpAndSettle();
  });

  testWidgets('up to date shows the version in a snackbar', (tester) async {
    await tester.pumpWidget(_host(CheckForUpdatesTile(service: service)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check for updates'));
    service.result.complete(UpdateOutcome.upToDate);
    await tester.pumpAndSettle();
    expect(
      find.text("You're on the latest version (1.0.6 · 108)"),
      findsOneWidget,
    );
  });

  const messages = {
    UpdateOutcome.started: 'Downloading the update…',
    UpdateOutcome.notTester: "This device isn't signed in as an invited tester",
    UpdateOutcome.network: 'No connection. Check your internet and try again',
    UpdateOutcome.failed: "Couldn't check for updates. Try again",
  };
  for (final entry in messages.entries) {
    testWidgets('${entry.key.name} shows its message', (tester) async {
      await tester.pumpWidget(_host(CheckForUpdatesTile(service: service)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check for updates'));
      service.result.complete(entry.key);
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsOneWidget);
    });
  }

  testWidgets('cancelled shows nothing and returns to idle', (tester) async {
    await tester.pumpWidget(_host(CheckForUpdatesTile(service: service)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check for updates'));
    service.result.complete(UpdateOutcome.cancelled);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('leaving the screen mid-check does not throw', (tester) async {
    await tester.pumpWidget(_host(CheckForUpdatesTile(service: service)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check for updates'));
    await tester.pump();
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    service.result.complete(UpdateOutcome.upToDate);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('hidden when not supported', (tester) async {
    final unsupported = _FakeService(supportedFlag: false);
    await tester.pumpWidget(_host(CheckForUpdatesTile(service: unsupported)));
    await tester.pumpWidget(_host(CheckForUpdatesButton(service: unsupported)));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.system_update), findsNothing);
  });

  testWidgets('icon button has the tooltip and runs the same check', (
    tester,
  ) async {
    await tester.pumpWidget(_host(CheckForUpdatesButton(service: service)));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Check for updates'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.system_update));
    service.result.complete(UpdateOutcome.upToDate);
    await tester.pumpAndSettle();
    expect(service.calls, 1);
    expect(
      find.text("You're on the latest version (1.0.6 · 108)"),
      findsOneWidget,
    );
    expect(
      service.lastFailedMessage,
      "The update couldn't be installed. Try again",
    );
  });

  testWidgets('up to date without a known version says so plainly', (
    tester,
  ) async {
    service = _FakeService(version: null);
    await tester.pumpWidget(_host(CheckForUpdatesTile(service: service)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check for updates'));
    service.result.complete(UpdateOutcome.upToDate);
    await tester.pumpAndSettle();
    expect(find.text("You're on the latest version"), findsOneWidget);
  });
}
