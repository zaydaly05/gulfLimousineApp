import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/theme/app_theme.dart';
import 'package:gulflimousine_travel/core/widgets/language_picker.dart';
import 'package:gulflimousine_travel/core/widgets/status_colors.dart';
import 'package:gulflimousine_travel/core/widgets/status_pill.dart';
import 'package:gulflimousine_travel/features/payments/widgets/payment_method_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Flutter's accessibility guidelines on shared widgets: tap targets big
/// enough, tappable things labelled, text readable against its background.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  Future<void> pump(WidgetTester tester, Widget child) {
    return tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(body: ListView(children: [child])),
      ),
    );
  }

  testWidgets(
    'PaymentMethodTile meets tap-target, label and contrast guidelines',
    (tester) async {
      final handle = tester.ensureSemantics();
      await pump(
        tester,
        PaymentMethodTile(
          icon: Icons.credit_card,
          title: 'Credit / Debit Card',
          subtitle: 'Pay when you collect the car',
          onTap: () {},
        ),
      );

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    },
  );

  testWidgets('StatusPill text is readable and announced', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, const StatusPill(label: 'CANCELLED', color: Colors.red));

    expect(find.bySemanticsLabel('CANCELLED'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('icon buttons expose their tooltip to screen readers', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(
      tester,
      IconButton(
        tooltip: 'Delete',
        icon: const Icon(Icons.delete),
        onPressed: () {},
      ),
    );

    expect(find.byTooltip('Delete'), findsOneWidget);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  // Every hue a status can take, across bookings, tickets, extra-km and
  // payments. The pill must stay readable whatever card it sits on.
  final statusColors = <Color>{
    for (final s in ['confirmed', 'cancelled', 'pending'])
      bookingStatusColor(s),
    for (final s in ['paid', 'waived', 'pending']) violationStatusColor(s),
    Colors.orange,
    Colors.green,
    Colors.red,
    Colors.grey,
  };

  test('StatusPill fill clears 4.5:1 with white text for every status', () {
    for (final color in statusColors) {
      final ratio = StatusPill.contrastWithWhite(StatusPill.fillFor(color));
      expect(ratio, greaterThanOrEqualTo(4.5), reason: '$color -> $ratio');
    }
  });

  for (final surface in [Colors.white, Colors.grey.shade900]) {
    testWidgets('StatusPill passes the contrast guideline on $surface', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            backgroundColor: surface,
            body: Wrap(
              children: [
                for (final c in statusColors)
                  StatusPill(label: 'PENDING', color: c),
              ],
            ),
          ),
        ),
      );
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  }

  testWidgets('StatusPill renders at 200% text scale without overflow', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: Row(
              children: [
                const Expanded(child: Text('Mercedes S-Class')),
                StatusPill(label: 'CONFIRMED', color: Colors.green),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('language pill is a labelled tap target of at least 44px', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester, const Center(child: LanguageToggleButton()));

    final size = tester.getSize(find.byType(InkWell));
    expect(size.height, greaterThanOrEqualTo(44));
    expect(size.width, greaterThanOrEqualTo(44));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    handle.dispose();
  });

  // The one-line "fix" for an overflow at large text is to clamp scaling;
  // it silently breaks the user's setting while every guideline stays green.
  test('lib/ never clamps or overrides the user text scale', () {
    final banned = RegExp(r'withClampedTextScaling|textScaleFactor');
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (banned.hasMatch(lines[i])) offenders.add('${f.path}:${i + 1}');
      }
    }
    expect(offenders, isEmpty);
  });

  testWidgets('themed orange buttons and FABs pass the contrast guideline', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () {},
            icon: const Icon(Icons.add),
            label: const Text('Add'),
          ),
          body: Column(
            children: [
              ElevatedButton(onPressed: () {}, child: const Text('Book now')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                onPressed: () {},
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });
}
