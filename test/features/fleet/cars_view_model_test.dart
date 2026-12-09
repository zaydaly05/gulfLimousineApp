import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/car_repository.dart';
import 'package:gulflimousine_travel/features/fleet/view_models/cars_view_model.dart';

void main() {
  late CarsViewModel vm;
  late StreamController<Set<String>> favorites;

  setUp(() async {
    final db = FakeFirebaseFirestore();
    Future<void> car(String id, Map<String, dynamic> data) =>
        db.collection('cars').doc(id).set(data);
    await car('s', {
      'name': 'S-Class',
      'brand': 'Mercedes',
      'price_per_day': '2500',
    });
    await car('x', {
      'name': 'X5',
      'name_ar': 'إكس',
      'brand': 'BMW',
      'price_per_day': 1800,
    });
    await car('g', {
      'name': 'G-Class',
      'brand': 'Mercedes',
      'available': false,
    });
    favorites = StreamController<Set<String>>();
    vm = CarsViewModel(
      repository: CarRepository(db),
      favoriteIds: favorites.stream,
    );
    await pumpEventQueue();
  });
  tearDown(() async {
    vm.dispose();
    await favorites.close();
  });

  List<String> shown() => [for (final c in vm.visibleCars) c['id'] as String];

  test('shows available cars only, with brands from the whole fleet', () {
    expect(shown()..sort(), ['s', 'x']);
    expect(vm.brands, ['All', 'BMW', 'Mercedes']);
  });

  test('filters by brand and by search in either language', () {
    vm.selectBrand('BMW');
    expect(shown(), ['x']);
    vm.selectBrand('All');
    vm.search('إكس');
    expect(shown(), ['x']);
    vm.search('merc');
    expect(shown(), ['s']);
  });

  test('prices from text or numbers', () {
    final s = vm.visibleCars.firstWhere((c) => c['id'] == 's');
    expect(s['pricePerDay'], 2500.0);
  });

  test('follows the favourites', () async {
    favorites.add({'x'});
    await pumpEventQueue();
    expect(vm.isFavorite('x'), isTrue);
    expect(vm.isFavorite('s'), isFalse);
  });
}
