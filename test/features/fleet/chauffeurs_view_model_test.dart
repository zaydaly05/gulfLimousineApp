import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/chauffeur_repository.dart';
import 'package:gulflimousine_travel/features/fleet/view_models/chauffeurs_view_model.dart';

void main() {
  late FakeFirebaseFirestore db;
  late ChauffeursViewModel vm;
  setUp(() {
    db = FakeFirebaseFirestore();
    vm = ChauffeursViewModel(repository: ChauffeurRepository(db));
  });
  tearDown(() => vm.dispose());

  test('adds, edits and deletes chauffeurs', () async {
    expect(
      await vm.save(name: '  Omar ', phone: ' 010 ', active: true),
      isTrue,
    );
    await pumpEventQueue();
    final omar = vm.chauffeurs.single;
    expect(omar.name, 'Omar');
    expect(omar.phone, '010');
    expect(omar.active, isTrue);
    expect(
      (await db.collection('chauffeurs').doc(omar.id).get())['createdAt'],
      isNotNull,
    );

    await vm.save(id: omar.id, name: 'Omar K', phone: '010', active: false);
    await pumpEventQueue();
    expect(vm.chauffeurs.single.name, 'Omar K');
    expect(vm.chauffeurs.single.active, isFalse);

    await vm.delete(omar.id);
    await pumpEventQueue();
    expect(vm.chauffeurs, isEmpty);
  });

  test('a blank name is refused without saving', () async {
    expect(await vm.save(name: '  ', phone: '010', active: true), isFalse);
    expect((await db.collection('chauffeurs').get()).docs, isEmpty);
  });
}
