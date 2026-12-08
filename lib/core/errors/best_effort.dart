import 'package:flutter/foundation.dart';

/// Awaits a side write (a notification, an odometer sync) without letting
/// its failure fail the main action, e.g. when security rules block it.
Future<void> bestEffort(Future<void> write) async {
  try {
    await write;
  } catch (e) {
    debugPrint('Best-effort write failed: $e');
  }
}
