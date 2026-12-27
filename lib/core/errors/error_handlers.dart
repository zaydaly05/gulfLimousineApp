import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../l10n/locale_service.dart';

/// Installs the app's two global error handlers. Call first in `main()`,
/// right after `WidgetsFlutterBinding.ensureInitialized()`, so nothing that
/// runs later can fail unseen.
///
/// - [FlutterError.onError]: errors thrown during build, layout and paint.
/// - [PlatformDispatcher.onError]: uncaught asynchronous errors.
///
/// - [ErrorWidget.builder]: what a customer sees where a piece of a screen
///   failed to draw. Development builds keep Flutter's detailed red box.
///
/// Together they cover every path, so no `runZonedGuarded` is needed.
void installErrorHandlers() {
  FlutterError.onError = (FlutterErrorDetails details) {
    try {
      FlutterError.presentError(details);
    } catch (_) {
      // An error handler must never throw (it would recurse into itself),
      // so a failure here is deliberately discarded.
    }
  };

  if (kReleaseMode) ErrorWidget.builder = (_) => const BrokenPiece();

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    try {
      debugPrint('Uncaught async error: $error\n$stack');
    } catch (_) {
      // Same reason as above: never let the error handler throw.
    }
    // Always true: `false` hands the error to the engine's fallback, which
    // may terminate the app.
    return true;
  };
}

/// Stands in for a piece of a screen that failed to draw, so the rest of
/// the screen stays usable. Works with no theme or directionality above it.
class BrokenPiece extends StatelessWidget {
  const BrokenPiece({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: LocaleService.instance.textDirection,
      child: Container(
        color: Colors.grey.shade200,
        padding: const EdgeInsets.all(16),
        alignment: Alignment.center,
        child: Text(
          tr('somethingWentWrong'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.black87,
            fontSize: 14,
            fontWeight: FontWeight.normal,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }
}
