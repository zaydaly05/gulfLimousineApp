import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/mvvm/view_model.dart';
import 'package:gulflimousine_travel/core/mvvm/view_model_builder.dart';

class _Counter extends ViewModel {
  int value = 0;
  bool disposed = false;
  void increment() {
    value++;
    notifyListeners();
  }

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}

void main() {
  testWidgets('creates the view model once and rebuilds when it changes', (
    tester,
  ) async {
    var created = 0;
    late _Counter vm;
    Widget host() => MaterialApp(
      home: ViewModelBuilder<_Counter>(
        create: () {
          created++;
          return vm = _Counter();
        },
        builder: (context, vm) => Text('${vm.value}'),
      ),
    );

    await tester.pumpWidget(host());
    expect(find.text('0'), findsOneWidget);

    vm.increment();
    await tester.pump();
    expect(find.text('1'), findsOneWidget);

    await tester.pumpWidget(host()); // parent rebuild
    expect(created, 1, reason: 'state survives parent rebuilds');
  });

  testWidgets('disposes the view model when the view goes away', (
    tester,
  ) async {
    late _Counter vm;
    await tester.pumpWidget(
      ViewModelBuilder<_Counter>(
        create: () => vm = _Counter(),
        builder: (_, _) => const SizedBox(),
      ),
    );
    await tester.pumpWidget(const SizedBox());
    expect(vm.disposed, isTrue);
  });

  test('a disposed view model ignores late notifications', () {
    // An await that finishes after the user left must not throw.
    final vm = _Counter()..dispose();
    expect(vm.increment, returnsNormally);
  });
}
