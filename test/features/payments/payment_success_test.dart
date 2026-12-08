import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/motion/check_mark.dart';
import 'package:gulflimousine_travel/features/payments/views/payment_success_screen.dart';

Widget _app(Widget home, {bool reduce = false}) => MaterialApp(
  builder: (context, c) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
    child: c!,
  ),
  home: home,
);

double _progress(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(
      of: find.byType(AnimatedCheckMark),
      matching: find.byType(CustomPaint),
    ),
  );
  return (paint.painter! as CheckMarkPainter).progress;
}

List<String> _recordHaptics(WidgetTester tester) {
  final calls = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        calls.add(call.arguments as String);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return calls;
}

void main() {
  testWidgets('celebrate draws the check and fires a success haptic', (
    tester,
  ) async {
    final haptics = _recordHaptics(tester);
    await tester.pumpWidget(
      _app(const PaymentSuccessScreen(title: 'Paid', celebrate: true)),
    );
    expect(_progress(tester), 0.0);
    await tester.pumpAndSettle();
    expect(_progress(tester), 1.0);
    expect(haptics, ['HapticFeedbackType.mediumImpact']);
  });

  testWidgets('calm variant fires a selection haptic and no stroke animation', (
    tester,
  ) async {
    final haptics = _recordHaptics(tester);
    await tester.pumpWidget(_app(const PaymentSuccessScreen(title: 'Sent')));
    expect(_progress(tester), 1.0);
    await tester.pumpAndSettle();
    expect(haptics, ['HapticFeedbackType.selectionClick']);
  });

  testWidgets(
    'reduce motion: check fully drawn on frame 0 and the haptic still fires',
    (tester) async {
      final haptics = _recordHaptics(tester);
      await tester.pumpWidget(
        _app(
          const PaymentSuccessScreen(title: 'Paid', celebrate: true),
          reduce: true,
        ),
      );
      expect(_progress(tester), 1.0);
      await tester.pump();
      expect(haptics, ['HapticFeedbackType.mediumImpact']);
    },
  );

  testWidgets('success screen passes the contrast guideline', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(const PaymentSuccessScreen(title: 'Paid', celebrate: true)),
    );
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });
}
