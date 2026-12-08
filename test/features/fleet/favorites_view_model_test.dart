import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/fleet/models/favorite_car.dart';
import 'package:gulflimousine_travel/features/fleet/view_models/favorites_view_model.dart';

void main() {
  test('FavoriteCar reads the saved copy and its car map', () {
    final car = FavoriteCar('c1', const {
      'name': 'S-Class',
      'brand': 'Mercedes',
      'price_per_day': 2500,
      'image_url': 'https://x/y.jpg',
    });
    expect(car.name, 'S-Class');
    expect(car.pricePerDay, 2500);
    expect(car.asCar['id'], 'c1');
    expect(car.asCar['imageUrl'], 'https://x/y.jpg');
  });

  test('openCar loads the live car once per double tap', () async {
    final gate = Completer<Map<String, dynamic>?>();
    var loads = 0;
    final vm = FavoritesViewModel(
      favorites: const Stream.empty(),
      liveCar: (id) {
        loads++;
        return gate.future;
      },
    );
    addTearDown(vm.dispose);

    final first = vm.openCar('c1');
    expect(vm.isOpening('c1'), isTrue);
    final second = vm.openCar('c1');
    gate.complete({'id': 'c1'});
    expect(await first, {'id': 'c1'});
    expect(await second, isNull);
    expect(loads, 1);

    // Once the first finished, the car can be opened again.
    unawaited(vm.openCar('c1'));
    expect(loads, 2);
  });

  test('toggle passes the car to the service', () async {
    final toggled = <String>[];
    final vm = FavoritesViewModel(
      favorites: const Stream.empty(),
      toggle: (id, car) async => toggled.add(id),
    );
    addTearDown(vm.dispose);
    await vm.toggle(FavoriteCar('c2', const {}));
    expect(toggled, ['c2']);
  });
}
