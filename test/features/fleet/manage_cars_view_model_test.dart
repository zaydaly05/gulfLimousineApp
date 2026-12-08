import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/car_repository.dart';
import 'package:gulflimousine_travel/features/fleet/models/car.dart';
import 'package:gulflimousine_travel/features/fleet/view_models/manage_cars_view_model.dart';

void main() {
  late FakeFirebaseFirestore db;
  setUp(() async {
    db = FakeFirebaseFirestore();
    await db.collection('cars').doc('c1').set({
      'name': 'S-Class',
      'brand': 'Mercedes',
      'price_per_day': 2500,
      'image_url': 'https://x/y.jpg',
      'public_id': 'cars/y',
    });
  });

  test('Car reads name, brand, price and image', () {
    final car = Car('c1', const {
      'name': 'S-Class',
      'price_per_day': 2500,
      'public_id': 'p',
    });
    expect(car.name, 'S-Class');
    expect(car.pricePerDay, 2500);
    expect(car.publicId, 'p');
    expect(Car('c', const {}).imageUrl, isNull);
  });

  test('deleting removes the car, then its image', () async {
    final deletedAssets = <String>[];
    final vm = ManageCarsViewModel(
      repository: CarRepository(db),
      deleteAsset: (id) async => deletedAssets.add(id),
    );
    addTearDown(vm.dispose);
    await pumpEventQueue();

    final imageKept = await vm.deleteCar(vm.cars.single);
    expect(imageKept, isFalse);
    expect((await db.collection('cars').doc('c1').get()).exists, isFalse);
    expect(deletedAssets, ['cars/y']);
  });

  test('a failed image delete still deletes the car and reports it', () async {
    final vm = ManageCarsViewModel(
      repository: CarRepository(db),
      deleteAsset: (_) async => throw StateError('cloud down'),
    );
    addTearDown(vm.dispose);
    await pumpEventQueue();
    expect(await vm.deleteCar(vm.cars.single), isTrue);
    expect((await db.collection('cars').doc('c1').get()).exists, isFalse);
  });

  test('uploading a photo saves its url, busy meanwhile', () async {
    final vm = ManageCarsViewModel(
      repository: CarRepository(db),
      pickAndUpload: () async => {
        'secure_url': 'https://new',
        'public_id': 'n',
      },
    );
    addTearDown(vm.dispose);
    final upload = vm.uploadImage('c1');
    expect(vm.isBusy, isTrue);
    expect(await upload, isTrue);
    expect(vm.isBusy, isFalse);
    final saved = (await db.collection('cars').doc('c1').get()).data()!;
    expect(saved['image_url'], 'https://new');
    expect(saved['public_id'], 'n');
  });

  test('cancelling the picker saves nothing', () async {
    final vm = ManageCarsViewModel(
      repository: CarRepository(db),
      pickAndUpload: () async => null,
    );
    addTearDown(vm.dispose);
    expect(await vm.uploadImage('c1'), isFalse);
  });
}
