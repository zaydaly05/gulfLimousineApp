import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/motion/motion.dart';
import 'package:gulflimousine_travel/core/motion/one_shot.dart';
import 'package:gulflimousine_travel/core/theme/app_theme.dart';

Widget _host(
  Widget child, {
  bool reduce = false,
  TextDirection direction = TextDirection.ltr,
}) => MaterialApp(
  theme: AppTheme.lightTheme,
  builder: (context, c) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
    child: Directionality(textDirection: direction, child: c!),
  ),
  home: Scaffold(body: Center(child: child)),
);

/// Every one-time effect in the kit.
final _effects = <String, Widget>{
  'IconPop': const IconPop(child: Icon(Icons.star)),
  'PhotoSettle': const PhotoSettle(child: SizedBox(width: 90, height: 60)),
  'GentleFloat': const GentleFloat(child: Icon(Icons.star)),
  'LimousineDrive': const LimousineDrive(),
  'PulseHalo': const PulseHalo(
    color: Colors.orange,
    radius: 8,
    child: SizedBox(width: 60, height: 60),
  ),
  'Confetti': const Confetti(colors: [Colors.orange], origin: Alignment.center),
  for (final style in ChartRevealStyle.values)
    'ChartReveal ${style.name}': ChartReveal(
      style: style,
      child: const SizedBox(width: 90, height: 60),
    ),
};

void main() {
  for (final MapEntry(key: name, value: effect) in _effects.entries) {
    testWidgets('$name plays once and stops', (tester) async {
      await tester.pumpWidget(_host(effect));
      // Fails by timing out if anything loops for ever.
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 8));
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('$name is still with reduce motion', (tester) async {
      await tester.pumpWidget(_host(effect, reduce: true));
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('$name can leave the screen half way', (tester) async {
      await tester.pumpWidget(_host(effect));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpWidget(_host(const SizedBox()));
      await tester.pump(const Duration(seconds: 8));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('an effect below the fold waits until it is scrolled to', (
    tester,
  ) async {
    var progress = 0.0;
    await tester.pumpWidget(
      _host(
        SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 1500, width: 400),
              OneShot(
                duration: MotionTokens.medium,
                whenVisible: true,
                builder: (_, t, _) {
                  progress = t;
                  return const SizedBox(height: 100);
                },
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(progress, 0);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -1400),
    );
    await tester.pumpAndSettle();
    expect(progress, 1);
  });

  testWidgets('FadeSlideIn from the start side is mirrored in Arabic', (
    tester,
  ) async {
    for (final (direction, side) in [
      (TextDirection.ltr, lessThan(400)),
      (TextDirection.rtl, greaterThan(400)),
    ]) {
      await tester.pumpWidget(
        _host(
          FadeSlideIn(
            key: ValueKey(direction),
            from: EnterFrom.start,
            child: const Text('Menu'),
          ),
          direction: direction,
        ),
      );
      expect(tester.getCenter(find.text('Menu')).dx, side);
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.text('Menu')).dx, closeTo(400, 0.5));
    }
  });

  testWidgets('RollingAmount rolls to a new value and announces the final', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    Widget at(double v) => _host(
      RollingAmount(value: v, format: (v) => 'EGP ${v.toStringAsFixed(2)}'),
    );
    await tester.pumpWidget(at(1000));
    expect(find.text('EGP 1000.00'), findsOneWidget);
    await tester.pumpWidget(at(3000.5));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('EGP 3000.50'), findsNothing);
    expect(find.bySemanticsLabel('EGP 3000.50'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('EGP 3000.50'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('ShakeOnError moves on each rejection and ends in place', (
    tester,
  ) async {
    Widget at(int n) =>
        _host(ShakeOnError(trigger: n, child: const Text('Email')));
    await tester.pumpWidget(at(0));
    final home = tester.getCenter(find.text('Email'));
    await tester.pumpWidget(at(1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.getCenter(find.text('Email')).dx, isNot(home.dx));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('Email')), home);
  });

  testWidgets('HoverLift lifts under a mouse only', (tester) async {
    await tester.pumpWidget(
      _host(const HoverLift(child: SizedBox(width: 100, height: 50))),
    );
    double scale() =>
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;
    expect(scale(), 1);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.byType(HoverLift)));
    await tester.pumpAndSettle();
    expect(scale(), greaterThan(1));
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(scale(), 1);
  });

  testWidgets('Parallax moves the photo inside its window on scroll', (
    tester,
  ) async {
    const photo = Key('photo');
    await tester.pumpWidget(
      _host(
        ListView(
          children: [
            const SizedBox(height: 400),
            const Parallax(
              height: 180,
              child: ColoredBox(key: photo, color: Colors.orange),
            ),
            for (var i = 0; i < 20; i++) const SizedBox(height: 100),
          ],
        ),
      ),
    );
    double inWindow() =>
        tester.getTopLeft(find.byKey(photo)).dy -
        tester.getTopLeft(find.byType(Parallax)).dy;
    final before = inWindow();
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(inWindow(), isNot(closeTo(before, 1)));
    // The photo always covers the window.
    expect(inWindow(), lessThanOrEqualTo(0.01));
    expect(
      tester.getBottomLeft(find.byKey(photo)).dy,
      greaterThanOrEqualTo(
        tester.getBottomLeft(find.byType(Parallax)).dy - 0.01,
      ),
    );
  });

  testWidgets('confetti never blocks a tap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        Stack(
          alignment: Alignment.center,
          children: [
            ElevatedButton(onPressed: () => taps++, child: const Text('Go')),
            const Positioned.fill(
              child: Confetti(
                colors: [Colors.orange],
                origin: Alignment.center,
              ),
            ),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 900));
    await tester.tap(find.text('Go'));
    expect(taps, 1);
    await tester.pumpAndSettle();
  });
}
