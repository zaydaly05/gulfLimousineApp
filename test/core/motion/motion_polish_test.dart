import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/motion/motion.dart';

Widget _host(Widget child, {bool reduce = false}) => MediaQuery(
  data: MediaQueryData(disableAnimations: reduce),
  child: MaterialApp(
    home: Scaffold(body: Center(child: child)),
  ),
);

double _scaleOf(WidgetTester tester) {
  final t = tester.widget<Transform>(
    find
        .descendant(
          of: find.byType(Pressable),
          matching: find.byType(Transform),
        )
        .first,
  );
  // x scale (z stays 1, so getMaxScaleOnAxis would always say 1).
  return t.transform.entry(0, 0);
}

void main() {
  group('Pressable', () {
    testWidgets('sinks slightly while held and returns on release', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          Pressable(
            onTap: () => taps++,
            child: const SizedBox(width: 100, height: 60, child: Text('Card')),
          ),
        ),
      );
      expect(_scaleOf(tester), 1.0);
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Card')),
      );
      await tester.pumpAndSettle();
      expect(_scaleOf(tester), closeTo(Pressable.pressedScale, 0.001));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_scaleOf(tester), 1.0);
      expect(taps, 1);
    });

    testWidgets('does not scale with reduce motion, but still taps', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          Pressable(
            onTap: () => taps++,
            child: const SizedBox(width: 100, height: 60, child: Text('Card')),
          ),
          reduce: true,
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Card')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_scaleOf(tester), 1.0);
      await gesture.up();
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets('without onTap it stays still and is not a button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(
          const Pressable(
            child: ColoredBox(
              color: Colors.black,
              child: SizedBox(width: 100, height: 60),
            ),
          ),
        ),
      );
      await tester.startGesture(tester.getCenter(find.byType(Pressable)));
      await tester.pumpAndSettle();
      expect(_scaleOf(tester), 1.0);
      handle.dispose();
    });
  });

  testWidgets('scalesChildTaps sinks a child that handles its own tap', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        Pressable(
          scalesChildTaps: true,
          child: SizedBox(
            width: 200,
            child: ListTile(title: const Text('Row'), onTap: () => taps++),
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Row')),
    );
    await tester.pumpAndSettle();
    expect(_scaleOf(tester), closeTo(Pressable.pressedScale, 0.001));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(taps, 1, reason: "the child's own tap still fires");
  });

  group('MotionSwitcher', () {
    testWidgets('cross-fades to new content keyed by childKey', (tester) async {
      Widget at(String text) =>
          _host(MotionSwitcher(childKey: ValueKey(text), child: Text(text)));
      await tester.pumpWidget(at('Loading'));
      await tester.pumpWidget(at('Done'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Loading'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('Loading'), findsNothing);
      expect(find.text('Done'), findsOneWidget);
    });

    testWidgets('swaps instantly with reduce motion', (tester) async {
      Widget at(String text) => _host(
        MotionSwitcher(childKey: ValueKey(text), child: Text(text)),
        reduce: true,
      );
      await tester.pumpWidget(at('Loading'));
      await tester.pumpWidget(at('Done'));
      await tester.pump();
      expect(find.text('Loading'), findsNothing);
    });
  });

  group('EntranceCascade', () {
    testWidgets('staggers each child in with FadeSlideIn, in order', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const EntranceCascade(children: [Text('A'), Text('B'), Text('C')]),
        ),
      );
      final items = tester
          .widgetList<FadeSlideIn>(find.byType(FadeSlideIn))
          .toList();
      expect(items.map((f) => f.index), [0, 1, 2]);
      await tester.pumpAndSettle();
      expect(find.text('C'), findsOneWidget);
    });

    testWidgets('lays children out as a column with the given alignment', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const EntranceCascade(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [Text('A')],
          ),
        ),
      );
      final column = tester.widget<Column>(find.byType(Column).last);
      expect(column.crossAxisAlignment, CrossAxisAlignment.stretch);
    });
  });

  testWidgets('cascadeIn wraps each child for any list, e.g. a ListView', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          height: 300,
          child: ListView(children: cascadeIn(const [Text('A'), Text('B')])),
        ),
      ),
    );
    final items = tester
        .widgetList<FadeSlideIn>(find.byType(FadeSlideIn))
        .toList();
    expect(items.map((f) => f.index), [0, 1]);
    await tester.pumpAndSettle();
    expect(find.text('B'), findsOneWidget);
  });
}
