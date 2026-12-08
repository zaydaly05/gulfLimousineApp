import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/car_repository.dart';
import 'package:gulflimousine_travel/data/models/fleet.dart';
import 'package:gulflimousine_travel/features/fleet/view_models/car_form_view_model.dart';

void main() {
  late FakeFirebaseFirestore db;
  setUp(() => db = FakeFirebaseFirestore());
  const black = [FleetColor(name: 'Black', count: 2)];

  test('a new car needs a colour and a photo', () async {
    final vm = CarFormViewModel(repository: CarRepository(db));
    expect(vm.problem(), isNotNull); // no colour
    vm.colors = black;
    expect(vm.problem(), isNotNull); // no photo
  });

  test('uploading sets the photo', () async {
    final vm = CarFormViewModel(
      repository: CarRepository(db),
      pickAndUpload: () async => {'secure_url': 'u', 'public_id': 'p'},
    );
    expect(await vm.uploadImage(), isTrue);
    expect(vm.imageUrl, 'u');
    expect(vm.publicId, 'p');
    vm.colors = black;
    expect(vm.problem(), isNull);
  });

  test('saving a new car stores the trimmed fields', () async {
    final vm = CarFormViewModel(
      repository: CarRepository(db),
      pickAndUpload: () async => {'secure_url': 'u', 'public_id': 'p'},
    )..colors = black;
    await vm.uploadImage();
    await vm.save(
      name: ' S ',
      nameAr: ' ',
      brand: ' Merc ',
      price: 100,
      seats: 4,
    );
    final car = (await db.collection('cars').get()).docs.single.data();
    expect(car['name'], 'S');
    expect(car.containsKey('name_ar'), isFalse);
    expect(car['brand'], 'Merc');
    expect(car['price_per_day'], 100);
    expect(car['seats'], 4);
    expect(car['fuel_type'], 'Petrol');
    expect(car['image_url'], 'u');
    expect(car['available'], isTrue);
  });

  test(
    'editing replaces the photo and deletes the old one after saving',
    () async {
      await db.collection('cars').doc('c1').set({
        'name': 'S',
        'image_url': 'old',
        'public_id': 'oldId',
        'colors': [black.first.toMap()],
      });
      final deleted = <String>[];
      final vm = CarFormViewModel(
        repository: CarRepository(db),
        carId: 'c1',
        initial: (await db.collection('cars').doc('c1').get()).data(),
        pickAndUpload: () async => {'secure_url': 'new', 'public_id': 'newId'},
        deleteAsset: (id) async => deleted.add(id),
      );
      expect(vm.colors.single.name, 'Black');
      expect(vm.imageUrl, 'old');
      await vm.uploadImage();
      expect(deleted, isEmpty);
      await vm.save(name: 'S2', nameAr: '', brand: 'B', price: 5);
      final car = (await db.collection('cars').doc('c1').get()).data()!;
      expect(car['name'], 'S2');
      expect(car['image_url'], 'new');
      expect(deleted, ['oldId']);
    },
  );
}
