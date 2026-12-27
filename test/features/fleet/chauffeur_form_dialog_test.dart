import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/fleet/view_models/chauffeurs_view_model.dart';
import 'package:gulflimousine_travel/features/fleet/widgets/chauffeur_form_dialog.dart';

class _FakeChauffeurs extends Fake implements ChauffeursViewModel {
  final saved = <String>[];
  Object? failure;

  @override
  Future<bool> save({
    String? id,
    required String name,
    required String phone,
    required bool active,
  }) async {
    if (failure case final failure?) throw failure;
    saved.add('$id $name $phone $active');
    return true;
  }
}

void main() {
  testWidgets('saving a chauffeur checks the form, then closes it', (t) async {
    final vm = _FakeChauffeurs();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => ChauffeurFormDialog(vm: vm),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(vm.saved, isEmpty, reason: 'the name is missing');

    await t.enterText(find.byType(TextFormField).first, 'Omar Ali');
    vm.failure = 'no connection';
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.byType(ChauffeurFormDialog), findsOneWidget);

    vm.failure = null;
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(vm.saved, ['null Omar Ali  true']);
    expect(find.byType(ChauffeurFormDialog), findsNothing);
  });
}
