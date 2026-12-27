import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/traffic_violations/widgets/my_ticket_card.dart';

void main() {
  testWidgets('a ticket is paid only while it is unpaid', (t) async {
    var paid = 0;
    Future<void> show(Map<String, dynamic> ticket) => t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MyTicketCard(
            ticket: {'car_name': 'BMW', 'amount': 500, ...ticket},
            onPay: () => paid++,
          ),
        ),
      ),
    );

    await show({'status': 'pending'});
    expect(find.text('UNPAID'), findsOneWidget);
    await t.tap(find.byType(ElevatedButton));
    expect(paid, 1);

    // Cash was chosen: the office confirms it, nothing more to pay here.
    await show({'status': 'pending', 'payment_method': 'cash'});
    expect(find.byType(ElevatedButton), findsNothing);

    await show({'status': 'paid'});
    expect(find.text('PAID'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);
  });
}
