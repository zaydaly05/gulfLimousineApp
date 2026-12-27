import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/widgets/dark_form_fields.dart';
import 'package:gulflimousine_travel/features/bookings/widgets/edit_booking_panels.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('payment panel hides the reference row when there is none', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const PaymentInfoPanel(method: 'cash', reference: '')),
    );
    expect(find.text('TXN-1'), findsNothing);

    await tester.pumpWidget(
      _host(const PaymentInfoPanel(method: 'cash', reference: 'TXN-1')),
    );
    expect(find.text('TXN-1'), findsOneWidget);
  });

  testWidgets('immobilizer switch is disabled while a toggle is in flight', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const ImmobilizerPanel(immobilized: true, onChanged: null)),
    );
    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
  });

  testWidgets('picker button reports taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        PickerButton(icon: Icons.place, text: 'Pickup', onTap: () => taps++),
      ),
    );
    await tester.tap(find.text('Pickup'));
    expect(taps, 1);
  });
}
