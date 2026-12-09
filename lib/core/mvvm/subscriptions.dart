import 'dart:async';

import 'package:flutter/foundation.dart';

import 'view_model.dart';

/// For a view model that follows several live queries at once: each
/// [watch] is listened to once, notifies the view on every event, and is
/// cancelled when the view model is disposed.
mixin Subscriptions on ViewModel {
  final _subscriptions = <StreamSubscription<Object?>>[];

  /// Calls [onData] for each event of [stream], then notifies. On an error
  /// [onError] runs instead (typically storing an empty value, so the view
  /// stops showing a spinner).
  @protected
  void watch<T>(
    Stream<T> stream,
    void Function(T value) onData, {
    void Function()? onError,
  }) {
    _subscriptions.add(
      stream.listen(
        (value) {
          onData(value);
          notifyListeners();
        },
        onError: (Object error) {
          debugPrint('Live query failed: $error');
          onError?.call();
          notifyListeners();
        },
      ),
    );
  }

  @override
  void dispose() {
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    super.dispose();
  }
}
