import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/motion/light_sweep.dart';
import 'package:gulflimousine_travel/core/motion/motion.dart';
import 'package:gulflimousine_travel/features/auth/views/intro_screen.dart';
import 'package:gulflimousine_travel/features/auth/views/login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _host(Widget child, {bool reduce = false}) => MaterialApp(
  builder: (context, c) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
    child: c!,
  ),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  testWidgets('LightSweep plays once and leaves the child unchanged', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const LightSweep(child: Text('Gulf'))));
    expect(find.text('Gulf'), findsOneWidget);
    // Delay, then one signature-length pass.
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(MotionTokens.signature ~/ 2);
    expect(find.byType(ShaderMask), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(ShaderMask), findsNothing);
    expect(find.text('Gulf'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('LightSweep renders only the child when reduce motion is on', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const LightSweep(child: Text('Gulf')), reduce: true),
    );
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.byType(ShaderMask), findsNothing);
    expect(find.text('Gulf'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('Skip on the intro navigates immediately mid-animation', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: IntroScreen()));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byType(TextButton));
    await tester.pump();
    await tester.pump(MotionTokens.medium);
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(IntroScreen), findsNothing);
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('login entrance sequence finishes within 500 ms', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    final slides = find.byType(FadeSlideIn);
    expect(slides, findsAtLeastNWidgets(5));
    // Real frames, so delayed steps start and tick as on a device.
    for (var t = 0; t < 500; t += 16) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    for (final element in slides.evaluate()) {
      final fade = tester.widget<FadeTransition>(
        find
            .descendant(
              of: find.byWidget(element.widget),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(fade.opacity.value, 1.0);
    }
  });
}
