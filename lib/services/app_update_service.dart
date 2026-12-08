import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What happened when the user asked to update.
enum UpdateOutcome { started, upToDate, notTester, network, cancelled, failed }

/// The installed app's version, e.g. `1.0.6 · 108`.
class AppVersion {
  const AppVersion(this.name, this.code);
  final String name;
  final int code;
  String get label => '$name · $code';
}

/// Talks to the Android side, which uses Firebase App Distribution to find,
/// download and install the newest build sent to invited testers.
class AppUpdateService {
  /// [supported] overrides the platform check (tests only).
  AppUpdateService({
    MethodChannel? channel,
    this.supported,
    this.timeLimit = const Duration(minutes: 3),
  }) : _channel = channel ?? const MethodChannel('gulf/app_update');

  /// The app-wide service; tests may replace it.
  static AppUpdateService instance = AppUpdateService();

  final MethodChannel _channel;
  final bool? supported;

  /// A check that hasn't answered by then counts as failed, so the button
  /// can never spin forever (e.g. sign-in left open and abandoned).
  final Duration timeLimit;

  /// Only Android builds are sent to testers, so only Android can update.
  bool get isSupported =>
      supported ?? (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);

  /// [failedMessage] is shown by Android if the download or install fails
  /// after this has already answered [UpdateOutcome.started].
  Future<UpdateOutcome> checkAndUpdate({String? failedMessage}) async {
    try {
      final answer = await _channel
          .invokeMethod<String>('check', {'failedMessage': ?failedMessage})
          .timeout(timeLimit);
      return UpdateOutcome.values.firstWhere(
        (o) => o.name == answer,
        orElse: () => UpdateOutcome.failed,
      );
    } catch (e) {
      debugPrint('Update check failed: $e');
      return UpdateOutcome.failed;
    }
  }

  Future<AppVersion?> currentVersion() async {
    try {
      final info = await _channel.invokeMapMethod<String, Object?>(
        'currentVersion',
      );
      final name = info?['name'];
      final code = info?['code'];
      if (name is! String || code is! int) return null;
      return AppVersion(name, code);
    } catch (_) {
      return null;
    }
  }
}
