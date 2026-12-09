import 'dart:async';

import 'view_model.dart';

/// Follows one live query for a view: [isLoading] until the first event,
/// then [value]; [error] if the stream fails. Listened to once for the
/// view's lifetime, so rebuilding the view never reopens it.
///
/// Extend it to add the screen's actions and derived getters.
class StreamViewModel<T> extends ViewModel {
  StreamViewModel(Stream<T> stream) {
    _subscription = stream.listen(
      (value) {
        _value = value;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object error) {
        _error = error;
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  late final StreamSubscription<T> _subscription;
  T? _value;
  bool _isLoading = true;
  Object? _error;

  T? get value => _value;
  bool get isLoading => _isLoading;
  Object? get error => _error;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
