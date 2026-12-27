import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/widgets/confirm_dialog.dart';
import 'package:gulflimousine_travel/core/widgets/dark_form_fields.dart';

void main() {
  Future<void> show(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: Center(child: child)),
    ),
  );

  testWidgets('a dialog confirms only when its button is tapped', (t) async {
    final answers = <bool>[];
    await show(
      t,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async => answers.add(await confirmDelete(context)),
          child: const Text('open'),
        ),
      ),
    );

    Future<void> answer(Future<void> Function() act) async {
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      await act();
      await t.pumpAndSettle();
    }

    await answer(() => t.tap(find.widgetWithText(TextButton, 'Cancel')));
    await answer(() => t.tapAt(const Offset(5, 5)));
    await answer(() => t.tap(find.widgetWithText(TextButton, 'Delete')));
    expect(answers, [false, false, true]);
  });

  testWidgets('a dropdown shows its hint for a value it does not offer', (
    t,
  ) async {
    String? picked;
    await show(
      t,
      DarkDropdownField(
        value: 'gone',
        options: const {'a': 'First', 'b': 'Second'},
        hint: 'Choose',
        decoration: darkInputDecoration('Car'),
        onChanged: (value) => picked = value,
      ),
    );
    expect(find.text('Choose'), findsOneWidget);

    await t.tap(find.byType(DarkDropdownField));
    await t.pumpAndSettle();
    await t.tap(find.text('Second').last);
    await t.pumpAndSettle();
    expect(picked, 'b');
  });

  testWidgets('a busy form cannot be sent again', (t) async {
    var sent = 0;
    Widget button({required bool busy}) =>
        DarkSubmitButton(label: 'Save', busy: busy, onPressed: () => sent++);

    await show(t, button(busy: false));
    await t.tap(find.text('Save'));
    await show(t, button(busy: true));
    await t.tap(find.byType(DarkSubmitButton));
    expect(sent, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
