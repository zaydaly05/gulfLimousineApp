import 'package:flutter/foundation.dart';

/// The "VM" in MVVM: a screen's state and actions, with no widgets in it.
///
/// A view model reads and writes through repositories and services, keeps
/// what the screen shows in fields, and calls [notifyListeners] when they
/// change. The view (a widget) only draws those fields and forwards taps.
/// Because it holds no `BuildContext`, a view model is tested with plain
/// unit tests.
///
/// Notifications after [dispose] are ignored, so an `await` that finishes
/// after the user left the screen never throws.
abstract class ViewModel extends ChangeNotifier {
  bool _disposed = false;

  bool get isDisposed => _disposed;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
