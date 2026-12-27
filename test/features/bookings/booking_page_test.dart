import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/theme/app_theme.dart';
import 'package:gulflimousine_travel/features/bookings/views/booking_page.dart';
import 'package:gulflimousine_travel/features/fleet/widgets/car_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

Widget _app(Widget home, {double textScale = 1}) => MaterialApp(
  theme: AppTheme.lightTheme,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: home,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  // The photo cache asks the phone for its folders. Without an answer, the
  // first test to show a photo failed whenever it ran on its own.
  final cache = Directory.systemTemp.createTempSync('booking_page_test');
  tearDownAll(() => cache.deleteSync(recursive: true));
  setUp(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => cache.path,
        ),
  );

  testWidgets('BookingPage shows the car header and the continue button', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const BookingPage(car: _car)));
    expect(find.text('S-Class'), findsWidgets);
    expect(find.byType(BackButton), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(BookingPage.continueKey),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(BookingPage.continueKey), findsOneWidget);
  });

  testWidgets('BookingPage meets tap-target, label and contrast guidelines', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(const BookingPage(car: _car)));
    // Measure the settled page, not the entrance fade's first frame.
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });

  testWidgets('BookingPage has no overflow at 200% text scale', (tester) async {
    await tester.pumpWidget(_app(const BookingPage(car: _car), textScale: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Rent expands the card into exactly one BookingPage, even on a double tap',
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
        ),
      );
      // Two taps landing in the same frame, before anything rebuilds.
      await tester.tap(find.byKey(CarCard.rentKey));
      await tester.tap(find.byKey(CarCard.rentKey));
      await tester.pumpAndSettle();
      expect(find.byType(BookingPage), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(BookingPage), findsNothing);
      expect(find.byKey(CarCard.rentKey), findsOneWidget);
    },
  );
}
