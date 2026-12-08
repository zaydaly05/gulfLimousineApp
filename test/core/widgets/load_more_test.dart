import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/widgets/load_more.dart';

void main() {
  Widget list({required VoidCallback onLoadMore, bool loading = false}) =>
      MaterialApp(
        home: LoadMoreListener(
          onLoadMore: onLoadMore,
          child: ListView(
            children: [
              for (var i = 0; i < 40; i++)
                SizedBox(height: 100, child: Text('item $i')),
              LoadMoreFooter(isLoadingMore: loading),
            ],
          ),
        ),
      );

  testWidgets('asks for more only near the end of the list', (tester) async {
    var asked = 0;
    await tester.pumpWidget(list(onLoadMore: () => asked++));

    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pump();
    expect(asked, 0, reason: 'still far from the end');

    await tester.fling(find.byType(ListView), const Offset(0, -6000), 3000);
    await tester.pumpAndSettle();
    expect(asked, greaterThan(0));
  });

  testWidgets('footer shows a spinner only while loading more', (tester) async {
    await tester.pumpWidget(list(onLoadMore: () {}, loading: true));
    await tester.fling(find.byType(ListView), const Offset(0, -6000), 3000);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpWidget(list(onLoadMore: () {}));
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
