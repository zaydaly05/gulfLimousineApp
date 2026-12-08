import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/l10n/locale_service.dart';
import 'package:gulflimousine_travel/core/motion/light_sweep.dart';
import 'package:gulflimousine_travel/core/motion/motion.dart';
import 'package:gulflimousine_travel/core/theme/app_theme.dart';
import 'package:gulflimousine_travel/features/auth/views/intro_screen.dart';
import 'package:gulflimousine_travel/features/bookings/views/booking_page.dart';
import 'package:gulflimousine_travel/features/fleet/widgets/car_card.dart';
import 'package:gulflimousine_travel/features/home/widgets/user_stat_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget home, {bool reduce = false}) => MaterialApp(
  theme: AppTheme.lightTheme,
  builder: (context, c) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
    child: c!,
  ),
  home: home,
);

Widget _list(List<String> ids) => _app(
  Scaffold(
    body: ListCascade(
      child: ListView.builder(
        itemCount: ids.length,
        itemBuilder: (context, i) => FadeSlideIn(
          key: ValueKey(ids[i]),
          index: i,
          child: SizedBox(height: 40, child: Text(ids[i])),
        ),
      ),
    ),
  ),
);

double _opacity(WidgetTester tester, String text) => tester
    .widget<FadeTransition>(
      find
          .ancestor(of: find.text(text), matching: find.byType(FadeTransition))
          .first,
    )
    .opacity
    .value;

const _car = <String, dynamic>{
  'id': 'c1',
  'name': 'S-Class',
  'brand': 'Mercedes',
  'fuel_type': 'petrol',
  'seats': 4,
  'pricePerDay': 3000.0,
  'price': '3000 EGP/day',
  'imageUrl': '',
};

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
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  testWidgets('removing an item above others does not replay the rest', (
    tester,
  ) async {
    await tester.pumpWidget(_list(['a', 'b', 'c']));
    await tester.pumpAndSettle();
    await tester.pumpWidget(_list(['b', 'c']));
    await tester.pump();
    expect(_opacity(tester, 'b'), 1.0);
    expect(_opacity(tester, 'c'), 1.0);
  });

  testWidgets(
    'items first built after the opening cascade appear in final state',
    (tester) async {
      await tester.pumpWidget(_list(['a', 'b']));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      // Like a card scrolled into view later.
      await tester.pumpWidget(_list(['a', 'b', 'z']));
      expect(_opacity(tester, 'z'), 1.0);
    },
  );

  test('iOS keeps the Cupertino transition and its swipe-back gesture', () {
    final builders = AppTheme.lightTheme.pageTransitionsTheme.builders;
    expect(
      builders[TargetPlatform.iOS],
      isA<CupertinoPageTransitionsBuilder>(),
    );
    expect(
      builders[TargetPlatform.android],
      isNot(isA<CupertinoPageTransitionsBuilder>()),
    );
  });

  testWidgets(
    'reduce motion: Rent opens the booking page with a fade, no zoom',
    (tester) async {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: ListView(
              children: [
                RentableCarCard(
                  car: _car,
                  isFavorite: false,
                  onToggleFavorite: () {},
                ),
              ],
            ),
          ),
          reduce: true,
        ),
      );
      await tester.tap(find.byKey(CarCard.rentKey));
      await tester.pumpAndSettle();
      final route = ModalRoute.of(tester.element(find.byType(BookingPage)));
      expect(route, isA<PageRouteBuilder<void>>());
    },
  );

  testWidgets('LightSweep visibly lights white text mid-pass', (tester) async {
    final boundary = GlobalKey();
    await tester.pumpWidget(
      _app(
        Scaffold(
          backgroundColor: Colors.black,
          body: Center(
            child: RepaintBoundary(
              key: boundary,
              child: const LightSweep(
                child: SizedBox(
                  width: 100,
                  height: 20,
                  child: ColoredBox(color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump(MotionTokens.signature ~/ 2);
    final render =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = (await tester.runAsync(() async {
      final image = await render.toImage();
      return image.toByteData(format: ui.ImageByteFormat.rawRgba);
    }))!;
    final i = (10 * 100 + 50) * 4;
    final rgb = [
      bytes.getUint8(i),
      bytes.getUint8(i + 1),
      bytes.getUint8(i + 2),
    ];
    expect(rgb, isNot([255, 255, 255]));
    await tester.pumpAndSettle();
  });

  testWidgets(
    'reduce motion: the intro brand is fully shown and readable on frame 0',
    (tester) async {
      await tester.pumpWidget(_app(const IntroScreen(), reduce: true));
      final fades = find.ancestor(
        of: find.byType(LightSweep),
        matching: find.byType(FadeTransition),
      );
      final inIntro = find
          .descendant(
            of: find.byType(IntroScreen),
            matching: find.byType(FadeTransition),
          )
          .evaluate()
          .map((e) => e.widget)
          .toSet();
      final checked = fades
          .evaluate()
          .map((e) => e.widget)
          .where(inIntro.contains);
      expect(checked.length, greaterThanOrEqualTo(2));
      for (final w in checked) {
        final fade = w as FadeTransition;
        expect(fade.opacity.value, 1.0);
        expect(fade.alwaysIncludeSemantics, isTrue);
      }
      await tester.pump(const Duration(seconds: 7));
      await tester.pumpAndSettle();
    },
  );

  test('a stat whose stream failed shows 0, not a dash', () {
    expect(
      statCount<int>(
        AsyncSnapshot.withError(ConnectionState.active, 'denied'),
        (n) => n,
      ),
      0,
    );
    expect(statCount<int>(const AsyncSnapshot.waiting(), (n) => n), isNull);
    expect(
      statCount<int>(
        const AsyncSnapshot.withData(ConnectionState.active, 7),
        (n) => n,
      ),
      7,
    );
  });

  testWidgets('picking a date gives a selection haptic', (tester) async {
    final haptics = _recordHaptics(tester);
    await tester.pumpWidget(_app(const BookingPage(car: _car)));
    await tester.tap(find.text(tr('pickupDate')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(haptics, contains('HapticFeedbackType.selectionClick'));
  });
}
