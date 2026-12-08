import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/admin/widgets/dashboard/dashboard_summary_panel.dart';

Widget _panel(List<DashboardSummaryItem> items) => MaterialApp(
  home: Scaffold(
    body: DashboardSummaryPanel(
      icon: Icons.gavel,
      title: 'Tickets',
      summary: '2 unpaid',
      managePage: const Text('MANAGE PAGE'),
      emptyTitle: 'Add one',
      emptySubtitle: 'Nothing pending',
      emptyPage: const Text('EMPTY PAGE'),
      items: items,
    ),
  ),
);

const _item = DashboardSummaryItem(
  icon: Icons.gavel,
  title: 'Omar',
  subtitle: 'Rental · BMW',
  amount: 'EGP 500',
);

void main() {
  testWidgets('no items: shows the call-to-action that opens emptyPage', (
    tester,
  ) async {
    await tester.pumpWidget(_panel(const []));
    expect(find.text('Add one'), findsOneWidget);
    await tester.tap(find.text('Add one'));
    await tester.pumpAndSettle();
    expect(find.text('EMPTY PAGE'), findsOneWidget);
  });

  testWidgets('items: shows each item, tapping one opens managePage', (
    tester,
  ) async {
    await tester.pumpWidget(_panel(const [_item]));
    expect(find.text('Add one'), findsNothing);
    expect(find.text('EGP 500'), findsOneWidget);
    await tester.tap(find.text('Omar'));
    await tester.pumpAndSettle();
    expect(find.text('MANAGE PAGE'), findsOneWidget);
  });
}
