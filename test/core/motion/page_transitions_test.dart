import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/motion/motion.dart';
import 'package:gulflimousine_travel/core/motion/page_transitions.dart';
import 'package:gulflimousine_travel/core/theme/app_theme.dart';

final _navKey = GlobalKey<NavigatorState>();

Widget _app({
  TextDirection direction = TextDirection.ltr,
  bool reduce = false,
}) => MaterialApp(
  navigatorKey: _navKey,
  theme: AppTheme.lightTheme,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
    child: Directionality(textDirection: direction, child: child!),
  ),
  home: const Scaffold(body: Text('first')),
);

/// The horizontal offset of the slide wrapping [page], or null if none.
double? _slideDx(WidgetTester tester, Finder page) {
  final slides = find.ancestor(
    of: page,
    matching: find.byType(SlideTransition),
  );
  if (slides.evaluate().isEmpty) return null;
  final slide = tester.widget<SlideTransition>(slides.first);
  return slide.position.value.dx;
}

Future<void> _pushSecond(WidgetTester tester) async {
  _navKey.currentState!.push(
    MaterialPageRoute<void>(
      builder: (_) => const Scaffold(body: Text('second')),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 150));
}

void main() {
  testWidgets('pushed page glides in from the end side in LTR', (tester) async {
    await tester.pumpWidget(_app());
    await _pushSecond(tester);
    expect(_slideDx(tester, find.text('second')), greaterThan(0));
    await tester.pumpAndSettle();
  });

  testWidgets('pushed page glides in from the start side in RTL', (
    tester,
  ) async {
    await tester.pumpWidget(_app(direction: TextDirection.rtl));
    await _pushSecond(tester);
    expect(_slideDx(tester, find.text('second')), lessThan(0));
    await tester.pumpAndSettle();
  });

  testWidgets('reduce motion uses a fade with no slide, done by 150 ms', (
    tester,
  ) async {
    await tester.pumpWidget(_app(reduce: true));
    await _pushSecond(tester);
    final dx = _slideDx(tester, find.text('second'));
    expect(dx == null || dx == 0, isTrue);
    final fades = find.ancestor(
      of: find.text('second'),
      matching: find.byType(FadeTransition),
    );
    expect(tester.widget<FadeTransition>(fades.first).opacity.value, 1.0);
    await tester.pumpAndSettle();
  });

  testWidgets('fadeThroughRoute replaces the page and settles within medium', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    _navKey.currentState!.pushReplacement(
      fadeThroughRoute<void>((_) => const Scaffold(body: Text('replaced'))),
    );
    await tester.pump();
    await tester.pump(MotionTokens.medium);
    // One more frame for the navigator to dispose the replaced route.
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('first'), findsNothing);
    expect(find.text('replaced'), findsOneWidget);
  });
}
