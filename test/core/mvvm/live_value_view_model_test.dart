import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/mvvm/live_value_view_model.dart';

void main() {
  late StreamController<int> source;
  setUp(() => source = StreamController<int>());
  tearDown(() => source.close());

  test(
    'shows the initial value until the stream speaks, then follows it',
    () async {
      final vm = LiveValueViewModel<int>(source.stream, initial: 1);
      addTearDown(vm.dispose);
      expect(vm.value, 1);

      var notified = 0;
      vm.addListener(() => notified++);
      source.add(2);
      await pumpEventQueue();
      expect(vm.value, 2);
      expect(notified, 1);
    },
  );

  test('keeps the last value and records an error', () async {
    final vm = LiveValueViewModel<int>(source.stream, initial: 1);
    addTearDown(vm.dispose);
    source.addError(StateError('offline'));
    await pumpEventQueue();
    expect(vm.value, 1);
    expect(vm.error, isA<StateError>());
  });

  test('dispose stops listening', () {
    LiveValueViewModel<int>(source.stream, initial: 1).dispose();
    expect(source.hasListener, isFalse);
  });
}
