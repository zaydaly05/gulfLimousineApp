import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/motion/motion.dart';
import 'package:gulflimousine_travel/core/widgets/status_pill.dart';
import 'package:gulflimousine_travel/features/home/widgets/user_stat_card.dart';

Widget _host(Widget child, {bool reduce = false}) => MaterialApp(
  builder: (context, c) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
    child: c!,
  ),
  home: Scaffold(
    body: Center(child: SizedBox(width: 120, child: child)),
  ),
);

Widget _card(int? value) => UserStatCard(
  title: 'Bookings',
  icon: Icons.calendar_today_outlined,
  accent: Colors.orange,
  value: value,
  onTap: () {},
);

void main() {
  testWidgets(
    'stat card counts up on first load and announces the final value',
    (tester) async {
      final handle = tester.ensureSemantics();
      // Stream not loaded yet, then the first value arrives.
      await tester.pumpWidget(_host(_card(null)));
      await tester.pumpWidget(_host(_card(30)));
      final node = tester.getSemantics(find.bySemanticsLabel('Bookings'));
      expect(node.value, '30');
      expect(node.flagsCollection.isButton, isTrue);
      await tester.pump(const Duration(milliseconds: 300));
      final mid = int.parse(
        tester
            .widget<Text>(
              find.descendant(
                of: find.byType(CountUpText),
                matching: find.byType(Text),
              ),
            )
            .data!,
      );
      expect(mid, inExclusiveRange(0, 30));
      await tester.pumpAndSettle();
      expect(find.text('30'), findsOneWidget);
      handle.dispose();
    },
  );

  testWidgets(
    'stat card does not replay the count when the stream emits a new value',
    (tester) async {
      await tester.pumpWidget(_host(_card(3)));
      await tester.pumpAndSettle();
      await tester.pumpWidget(_host(_card(4)));
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.text('4'), findsOneWidget);
      expect(find.text('0'), findsNothing);
    },
  );

  testWidgets('StatusPill cross-fades on label change and keeps contrast', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(const StatusPill(label: 'Pending', color: Colors.orange)),
    );
    await tester.pumpWidget(
      _host(const StatusPill(label: 'Confirmed', color: Colors.green)),
    );
    await tester.pump(MotionTokens.medium ~/ 2);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Confirmed'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Pending'), findsNothing);
    expect(find.text('Confirmed'), findsOneWidget);
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });

  testWidgets('StatusPill switches instantly when reduce motion is on', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const StatusPill(label: 'Pending', color: Colors.orange),
        reduce: true,
      ),
    );
    await tester.pumpWidget(
      _host(
        const StatusPill(label: 'Confirmed', color: Colors.green),
        reduce: true,
      ),
    );
    await tester.pump();
    expect(find.text('Pending'), findsNothing);
    expect(find.text('Confirmed'), findsOneWidget);
  });

  testWidgets(
    'ShimmerBox is excluded from semantics and static under reduce motion',
    (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _host(const ShimmerBox(width: 100, height: 96), reduce: true),
      );
      await tester.pump();
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(
        find.descendant(
          of: find.byType(ShimmerBox),
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
      handle.dispose();
    },
  );
}
