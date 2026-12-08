import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/motion/motion.dart';

Widget _host(Widget child, {bool reduce = false}) => MediaQuery(
  data: MediaQueryData(disableAnimations: reduce),
  child: Directionality(textDirection: TextDirection.ltr, child: child),
);

double _opacityOf(WidgetTester tester, Finder child) {
  final fade = tester.widget<FadeTransition>(
    find.ancestor(of: child, matching: find.byType(FadeTransition)).first,
  );
  return fade.opacity.value;
}

void main() {
  testWidgets(
    'FadeSlideIn shows its child at final opacity on frame 0 when reduce motion is on',
    (tester) async {
      await tester.pumpWidget(
        _host(const FadeSlideIn(child: Text('Hello')), reduce: true),
      );
      expect(_opacityOf(tester, find.text('Hello')), 1.0);
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
    },
  );

  testWidgets(
    'FadeSlideIn animates in and its child is in the semantics tree from frame 0',
    (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_host(const FadeSlideIn(child: Text('Hello'))));
      expect(find.bySemanticsLabel('Hello'), findsOneWidget);
      expect(_opacityOf(tester, find.text('Hello')), lessThan(1.0));
      await tester.pumpAndSettle();
      expect(_opacityOf(tester, find.text('Hello')), 1.0);
      handle.dispose();
    },
  );

  testWidgets('FadeSlideIn stagger delay is capped at staggerMaxItems', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const Column(
          children: [
            FadeSlideIn(index: 8, child: Text('eight')),
            FadeSlideIn(index: 20, child: Text('twenty')),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      _opacityOf(tester, find.text('twenty')),
      _opacityOf(tester, find.text('eight')),
    );
    await tester.pumpAndSettle();
  });

  testWidgets(
    'CountUpText announces the final value immediately and counts on first build',
    (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_host(const CountUpText(value: 42)));
      expect(
        tester.getSemantics(find.byType(CountUpText)),
        matchesSemantics(value: '42'),
      );
      await tester.pump(const Duration(milliseconds: 300));
      final mid = int.parse(tester.widget<Text>(find.byType(Text)).data!);
      expect(mid, inExclusiveRange(0, 42));
      await tester.pumpAndSettle();
      expect(find.text('42'), findsOneWidget);
      handle.dispose();
    },
  );

  testWidgets('CountUpText does not recount from zero when the value changes', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const CountUpText(value: 42)));
    await tester.pumpAndSettle();
    await tester.pumpWidget(_host(const CountUpText(value: 43)));
    expect(find.text('43'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('0'), findsNothing);
    expect(find.text('43'), findsOneWidget);
  });

  testWidgets(
    'CountUpText shows the final value immediately when reduce motion is on',
    (tester) async {
      await tester.pumpWidget(
        _host(const CountUpText(value: 42), reduce: true),
      );
      expect(find.text('42'), findsOneWidget);
    },
  );

  testWidgets('ShimmerBox is excluded from semantics', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_host(const ShimmerBox(width: 100, height: 20)));
    expect(find.byType(ExcludeSemantics), findsWidgets);
    handle.dispose();
  });

  testWidgets('ShimmerBox is static when reduce motion is on', (tester) async {
    await tester.pumpWidget(
      _host(const ShimmerBox(width: 100, height: 20), reduce: true),
    );
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  test('no motion curve overshoots', () {
    for (final curve in [
      MotionTokens.enter,
      MotionTokens.transition,
      MotionTokens.exit,
    ]) {
      for (var i = 0; i <= 100; i++) {
        final v = curve.transform(i / 100);
        expect(v, inInclusiveRange(0.0, 1.0), reason: '$curve at ${i / 100}');
      }
    }
  });

  test('motion durations match the spec', () {
    expect(MotionTokens.short, const Duration(milliseconds: 150));
    expect(MotionTokens.medium, const Duration(milliseconds: 300));
    expect(MotionTokens.long, const Duration(milliseconds: 450));
    expect(MotionTokens.signature, const Duration(milliseconds: 700));
  });
}
