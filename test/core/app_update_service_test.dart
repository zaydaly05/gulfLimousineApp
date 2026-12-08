import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/services/app_update_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('gulf/app_update');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void answer(Future<Object?>? Function(MethodCall call) handler) =>
      messenger.setMockMethodCallHandler(channel, handler);

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  final service = AppUpdateService(supported: true);

  test('check maps each channel answer to an outcome', () async {
    const expected = {
      'started': UpdateOutcome.started,
      'upToDate': UpdateOutcome.upToDate,
      'notTester': UpdateOutcome.notTester,
      'network': UpdateOutcome.network,
      'cancelled': UpdateOutcome.cancelled,
      'failed': UpdateOutcome.failed,
    };
    for (final entry in expected.entries) {
      answer((call) async {
        expect(call.method, 'check');
        return entry.key;
      });
      expect(await service.checkAndUpdate(), entry.value, reason: entry.key);
    }
  });

  test('unknown answer or PlatformException gives failed', () async {
    answer((_) async => 'somethingNew');
    expect(await service.checkAndUpdate(), UpdateOutcome.failed);
    answer((_) async => throw PlatformException(code: 'boom'));
    expect(await service.checkAndUpdate(), UpdateOutcome.failed);
  });

  test('MissingPluginException gives failed', () async {
    // No handler registered: the channel throws MissingPluginException.
    expect(await service.checkAndUpdate(), UpdateOutcome.failed);
  });

  test('currentVersion reads name and code', () async {
    answer((call) async {
      expect(call.method, 'currentVersion');
      return {'name': '1.0.6', 'code': 108};
    });
    final version = await service.currentVersion();
    expect(version?.label, '1.0.6 · 108');
  });

  test('currentVersion is null when the channel fails', () async {
    answer((_) async => throw PlatformException(code: 'boom'));
    expect(await service.currentVersion(), isNull);
  });

  test('check sends the translated failure text to Android', () async {
    Object? sent;
    answer((call) async {
      sent = call.arguments;
      return 'started';
    });
    await service.checkAndUpdate(failedMessage: 'Update failed');
    expect(sent, {'failedMessage': 'Update failed'});
  });

  test(
    'a check that never answers gives failed after the time limit',
    () async {
      final never = Completer<Object?>();
      answer((_) => never.future);
      final quick = AppUpdateService(
        supported: true,
        timeLimit: const Duration(milliseconds: 20),
      );
      expect(await quick.checkAndUpdate(), UpdateOutcome.failed);
    },
  );
}
