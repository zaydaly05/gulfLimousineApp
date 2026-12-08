import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/utils/stream_fallback.dart';

void main() {
  test('passes the primary through while it works', () async {
    final out = withFallbackOnError(
      Stream.fromIterable([1, 2]),
      () => fail('fallback not needed'),
    );
    expect(await out.toList(), [1, 2]);
  });

  test('switches to the fallback when the primary fails', () async {
    final primary = StreamController<int>();
    final out = withFallbackOnError(
      primary.stream,
      () => Stream.fromIterable([9]),
    ).toList();
    primary
      ..add(1)
      ..addError(StateError('needs an index'));
    expect(await out, [1, 9]);
    await primary.close();
  });

  test('cancelling stops the primary', () async {
    final primary = StreamController<int>();
    final sub = withFallbackOnError(
      primary.stream,
      Stream<int>.empty,
    ).listen((_) {});
    await pumpEventQueue();
    expect(primary.hasListener, isTrue);
    await sub.cancel();
    expect(primary.hasListener, isFalse);
    await primary.close();
  });
}
