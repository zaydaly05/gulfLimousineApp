import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/l10n/locale_service.dart';
import 'package:gulflimousine_travel/core/theme/app_theme.dart';
import 'package:gulflimousine_travel/core/widgets/dark_form_fields.dart';
import 'package:gulflimousine_travel/features/payments/views/card_payment.dart';
import 'package:gulflimousine_travel/features/support/views/contact_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Screens must fit a small phone, in both languages, for people who set
/// their phone to large text. A widget that overflows fails the test.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  tearDown(() => LocaleService.instance.setLocale(const Locale('en')));

  final screens = <String, Widget Function()>{
    'contact': () => const ContactScreen(),
    'card payment': () => const CardPaymentScreen(amount: 135000),
    'dropdown': () => Scaffold(
      body: DarkDropdownField(
        value: 'a',
        options: const {'a': 'Bank transfer to the company account'},
        decoration: const InputDecoration(icon: Icon(Icons.payment)),
        onChanged: (_) {},
      ),
    ),
  };

  for (final MapEntry(key: name, value: screen) in screens.entries) {
    for (final language in ['en', 'ar']) {
      for (final (width, scale) in [(320.0, 1.3), (360.0, 2.0)]) {
        testWidgets('$name fits ($language, $width wide, text x$scale)', (
          tester,
        ) async {
          await LocaleService.instance.setLocale(Locale(language));
          tester.view.physicalSize = Size(width, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: Directionality(
                  textDirection: LocaleService.instance.textDirection,
                  child: child!,
                ),
              ),
              home: screen(),
            ),
          );
          await tester.pump(const Duration(seconds: 1));

          final scrollable = find.byType(Scrollable);
          if (scrollable.evaluate().isNotEmpty) {
            await tester.drag(scrollable.first, const Offset(0, -2000));
            await tester.pump(const Duration(seconds: 1));
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
