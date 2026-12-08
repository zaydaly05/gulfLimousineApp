import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Haptic feedback for key moments. Fires even with reduced motion: it is
/// the confirmation channel that survives it. No-op on web and desktop.
abstract final class Haptics {
  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Light tick: toggles, chips, date picks, favorite.
  static Future<void> selection() async {
    if (_supported) await HapticFeedback.selectionClick();
  }

  /// Firmer: confirmed payment or booking.
  static Future<void> success() async {
    if (_supported) await HapticFeedback.mediumImpact();
  }
}
