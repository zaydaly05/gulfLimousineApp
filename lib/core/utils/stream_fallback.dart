import 'dart:async';

/// [primary], or [fallback] from the moment [primary] fails.
///
/// Used for ordered queries that can fail (a missing index, or documents
/// without the ordering field): the screen then shows the unordered
/// results instead of an error.
Stream<T> withFallbackOnError<T>(
  Stream<T> primary,
  Stream<T> Function() fallback,
) {
  late final StreamController<T> controller;
  StreamSubscription<T>? subscription;

  void listenTo(Stream<T> stream, {required bool canFallBack}) {
    subscription = stream.listen(
      controller.add,
      onError: (Object error, StackTrace stack) {
        if (!canFallBack) return controller.addError(error, stack);
        unawaited(subscription?.cancel());
        listenTo(fallback(), canFallBack: false);
      },
      onDone: () {
        if (!controller.isClosed) unawaited(controller.close());
      },
    );
  }

  controller = StreamController<T>(
    onListen: () => listenTo(primary, canFallBack: true),
    onPause: () => subscription?.pause(),
    onResume: () => subscription?.resume(),
    onCancel: () => subscription?.cancel(),
  );
  return controller.stream;
}
