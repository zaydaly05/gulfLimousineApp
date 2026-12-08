import 'dart:async';

import 'view_model.dart';

/// Follows one live value (a document, a setting) for a view.
///
/// Shows [initial] until the stream's first event, so a screen opened with
/// data in hand draws at once. The stream is listened to once for the
/// view's lifetime: rebuilding the view never reopens it.
class LiveValueViewModel<T> extends ViewModel {
  LiveValueViewModel(Stream<T> stream, {required T initial})
    : _value = initial {
    _subscription = stream.listen(
      (value) {
        _value = value;
        _error = null;
        notifyListeners();
      },
      onError: (Object error) {
        _error = error;
        notifyListeners();
      },
    );
  }

  late final StreamSubscription<T> _subscription;
  T _value;
  Object? _error;

  T get value => _value;
  Object? get error => _error;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
