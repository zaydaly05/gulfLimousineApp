import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/errors/error_handlers.dart';

void main() {
  // It replaces whatever failed, so nothing can be assumed to be above it.
  testWidgets('shows a plain message with no app or theme around it', (
    tester,
  ) async {
    await tester.pumpWidget(const BrokenPiece());

    expect(find.text('Something went wrong. Try again.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
