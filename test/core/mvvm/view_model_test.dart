import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/mvvm/stream_view_model.dart';
import 'package:gulflimousine_travel/core/mvvm/view_model.dart';

class _Form extends ViewModel {
  Future<int?> save(Future<int> Function() work) => runBusy(work);
}

void main() {
  group('runBusy', () {
    test('is busy while the work runs and returns its result', () async {
      final vm = _Form();
      final gate = Completer<int>();
      final states = <bool>[];
      vm.addListener(() => states.add(vm.isBusy));

      final result = vm.save(() => gate.future);
      expect(vm.isBusy, isTrue);
      gate.complete(7);
      expect(await result, 7);
      expect(vm.isBusy, isFalse);
      expect(states, [true, false]);
    });

    test('clears busy and rethrows when the work fails', () async {
      final vm = _Form();
      await expectLater(
        vm.save(() async => throw StateError('x')),
        throwsStateError,
      );
      expect(vm.isBusy, isFalse);
    });

    test('ignores a second tap while busy', () async {
      final vm = _Form();
      final gate = Completer<int>();
      var runs = 0;
      final first = vm.save(() {
        runs++;
        return gate.future;
      });
      final second = vm.save(() async {
        runs++;
        return 2;
      });
      gate.complete(1);
      expect(await first, 1);
      expect(await second, isNull);
      expect(runs, 1);
    });
  });

  group('StreamViewModel', () {
    test('loading, then the value, then errors', () async {
      final source = StreamController<String>();
      final vm = StreamViewModel<String>(source.stream);
      addTearDown(() async {
        vm.dispose();
        await source.close();
      });
      expect(vm.isLoading, isTrue);
      expect(vm.value, isNull);

      source.add('a');
      await pumpEventQueue();
      expect(vm.isLoading, isFalse);
      expect(vm.value, 'a');

      source.addError(StateError('offline'));
      await pumpEventQueue();
      expect(vm.error, isA<StateError>());
    });

    test('dispose stops listening', () async {
      final source = StreamController<String>();
      StreamViewModel<String>(source.stream).dispose();
      expect(source.hasListener, isFalse);
      await source.close();
    });
  });
}
