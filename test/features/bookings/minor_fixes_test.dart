import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/bookings/views/booking_page.dart';
import 'package:gulflimousine_travel/core/theme/app_theme.dart';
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

final _navKey = GlobalKey<NavigatorState>();

Widget _app(Widget home, {bool reduce = false}) => MaterialApp(
  navigatorKey: _navKey,
  theme: AppTheme.lightTheme,
  builder: (context, c) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
    child: c!,
  ),
  home: home,
);

Widget _cardList() => Scaffold(
  body: ListView(
    children: [
      RentableCarCard(car: _car, isFavorite: false, onToggleFavorite: () {}),
    ],
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  testWidgets('tapping Rent again while the card opens gives no extra haptic', (
    tester,
  ) async {
    final haptics = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments as String);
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
    await tester.pumpWidget(_app(_cardList()));
    await tester.tap(find.byKey(CarCard.rentKey));
    await tester.pump();
    for (var t = 0; t < 26; t++) {
      await tester.pump(const Duration(milliseconds: 16));
      for (final e in find.byKey(CarCard.rentKey).evaluate()) {
        await tester.tap(find.byWidget(e.widget).first, warnIfMissed: false);
      }
    }
    await tester.pumpAndSettle();
    expect(haptics, hasLength(1));
    expect(find.byType(BookingPage), findsOneWidget);
  });

  testWidgets('the card opens and closes within the 400 ms routine ceiling', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_cardList()));
    final container = tester.widget<OpenContainer<void>>(
      find.byType(OpenContainer<void>),
    );
    expect(
      container.transitionDuration,
      lessThanOrEqualTo(const Duration(milliseconds: 400)),
    );
  });

  testWidgets('reduce motion: Back starts fading out at once', (tester) async {
    await tester.pumpWidget(
      _app(const Scaffold(body: Text('first')), reduce: true),
    );
    _navKey.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('second')),
      ),
    );
    await tester.pumpAndSettle();
    _navKey.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.text('second'),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, lessThan(1.0));
    await tester.pumpAndSettle();
  });
}
