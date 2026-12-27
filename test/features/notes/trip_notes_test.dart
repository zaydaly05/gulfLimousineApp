import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/models/trip_note.dart';
import 'package:gulflimousine_travel/data/trip_note_repository.dart';
import 'package:gulflimousine_travel/features/notes/view_models/trip_notes_view_model.dart';
import 'package:gulflimousine_travel/features/notes/views/trip_notes_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

TripNote _note(String id, {String title = 'Flight', int day = 1}) => TripNote(
  id: id,
  title: title,
  body: 'MS 777',
  updatedAt: DateTime(2027, 1, day),
);

void main() {
  const repo = TripNoteRepository.instance;
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('creates, reads, updates and deletes notes', () async {
    await repo.add('u1', _note('a'));
    await repo.add('u1', _note('b', day: 2));
    expect((await repo.getAll('u1')).map((n) => n.id), ['b', 'a']);
    expect((await repo.getAll('u1')).last.body, 'MS 777');

    await repo.update('u1', _note('a', title: 'Hotel', day: 3));
    expect((await repo.getAll('u1')).map((n) => n.title), ['Hotel', 'Flight']);

    await repo.delete('u1', 'b');
    expect((await repo.getAll('u1')).map((n) => n.id), ['a']);

    await repo.deleteAll('u1');
    expect(await repo.getAll('u1'), isEmpty);
  });

  test("each account only sees its own notes", () async {
    await repo.add('u1', _note('a'));
    expect(await repo.getAll('u2'), isEmpty);
  });

  test('damaged storage reads as no notes instead of crashing', () async {
    SharedPreferences.setMockInitialValues({
      'trip_notes_u1': '{not json',
      'trip_notes_u2': '[1, {"id": "a", "title": "Ok"}]',
    });
    expect(await repo.getAll('u1'), isEmpty);
    expect((await repo.getAll('u2')).single.title, 'Ok');
  });

  testWidgets('add, edit and delete a note on screen', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TripNotesScreen(create: () => TripNotesViewModel(uid: 'u1')),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Flight');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Flight'), findsOneWidget);

    await tester.tap(find.text('Flight'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Hotel');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Flight'), findsNothing);
    expect(find.text('Hotel'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Hotel'), findsNothing);
    expect(await repo.getAll('u1'), isEmpty);
  });
}
