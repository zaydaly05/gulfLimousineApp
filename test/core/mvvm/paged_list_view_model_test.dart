import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/mvvm/paged_list_view_model.dart';

/// A source whose streams the test feeds by hand, recording each limit asked.
class _Source {
  final limits = <int>[];
  final controllers = <StreamController<List<int>>>[];

  Stream<List<int>> call(int limit) {
    limits.add(limit);
    final c = StreamController<List<int>>();
    controllers.add(c);
    return c.stream;
  }

  void emit(List<int> items) => controllers.last.add(items);
}

void main() {
  late _Source source;
  late PagedListViewModel<int> vm;

  setUp(() {
    source = _Source();
    vm = PagedListViewModel<int>(source.call, pageSize: 3);
  });
  tearDown(() async {
    vm.dispose();
    for (final c in source.controllers) {
      await c.close();
    }
  });

  test('asks for one page and is loading until it arrives', () async {
    expect(source.limits, [3]);
    expect(vm.isLoading, isTrue);

    source.emit([1, 2, 3]);
    await pumpEventQueue();

    expect(vm.isLoading, isFalse);
    expect(vm.items, [1, 2, 3]);
    expect(vm.hasMore, isTrue, reason: 'a full page means there may be more');
  });

  test(
    'loadMore asks for a bigger window and keeps old items meanwhile',
    () async {
      source.emit([1, 2, 3]);
      await pumpEventQueue();

      vm.loadMore();
      expect(source.limits, [3, 6]);
      expect(vm.isLoadingMore, isTrue);
      expect(vm.items, [1, 2, 3], reason: 'no flash of an empty list');

      source.emit([1, 2, 3, 4]);
      await pumpEventQueue();
      expect(vm.items, [1, 2, 3, 4]);
      expect(vm.isLoadingMore, isFalse);
      expect(vm.hasMore, isFalse, reason: 'fewer than asked means the end');
    },
  );

  test('loadMore does nothing at the end or while a page is loading', () async {
    vm.loadMore();
    expect(source.limits, [3], reason: 'first page still loading');

    source.emit([1]);
    await pumpEventQueue();
    vm.loadMore();
    expect(source.limits, [3], reason: 'already at the end');
  });

  test('live updates to the current window replace the items', () async {
    source.emit([1, 2]);
    await pumpEventQueue();
    source.emit([0, 1, 2]);
    await pumpEventQueue();
    expect(vm.items, [0, 1, 2]);
  });

  test('an error is kept and clears loading', () async {
    source.controllers.last.addError(StateError('offline'));
    await pumpEventQueue();
    expect(vm.error, isA<StateError>());
    expect(vm.isLoading, isFalse);
  });

  test('notifies listeners on each change', () async {
    var calls = 0;
    vm.addListener(() => calls++);
    source.emit([1, 2, 3]);
    await pumpEventQueue();
    vm.loadMore();
    expect(calls, 2);
  });

  test('dispose stops listening to the source', () async {
    vm.dispose();
    expect(source.controllers.last.hasListener, isFalse);
    vm = PagedListViewModel<int>(source.call, pageSize: 3); // for tearDown
  });
}
