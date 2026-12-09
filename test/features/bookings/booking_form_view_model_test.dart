import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/models/geo_location.dart';
import 'package:gulflimousine_travel/features/bookings/services/booking_service.dart';
import 'package:gulflimousine_travel/features/bookings/view_models/booking_form_view_model.dart';

const _car = {'id': 'c1', 'name': 'S', 'brand': 'M', 'pricePerDay': 100};

FleetAvailability _fleet(Map<String, int> free) => FleetAvailability(
  colors: [
    for (final e in free.entries)
      (name: e.key, total: e.value, available: e.value),
  ],
  totalAvailable: free.values.fold(0, (a, b) => a + b),
);

void main() {
  final day1 = DateTime(2027, 1, 1);
  final day3 = DateTime(2027, 1, 3);
  final last = DateTime(2028);
  const here = GeoLocation(lat: 1, lng: 2, address: 'A');

  BookingFormViewModel build(Future<FleetAvailability> Function() answer) =>
      BookingFormViewModel(
        _car,
        availability: ({
          required carId,
          required pickup,
          required returnDate,
        }) => answer(),
      );

  test(
    'checks availability once both dates are set, most free first',
    () async {
      final vm = build(() async => _fleet({'White': 1, 'Black': 3}));
      await vm.setPickupDate(day1, last: last);
      expect(vm.availability, isNull);
      await vm.setReturnDate(day3);
      expect(vm.availability?.totalAvailable, 4);
      expect(vm.priority, ['Black', 'White']);
      expect(vm.days, greaterThan(0));
    },
  );

  test('reordering keeps the customer order on the next check', () async {
    final vm = build(() async => _fleet({'White': 1, 'Black': 3}));
    await vm.setPickupDate(day1, last: last);
    await vm.setReturnDate(day3);
    expect(vm.move(0, 1), isTrue);
    expect(vm.move(0, -1), isFalse);
    expect(vm.priority, ['White', 'Black']);
    await vm.refreshAvailability();
    expect(vm.priority, ['White', 'Black']);
  });

  test('quantity is capped at the free cars', () async {
    final vm = build(() async => _fleet({'Black': 2}))..quantity = 5;
    await vm.setPickupDate(day1, last: last);
    await vm.setReturnDate(day3);
    expect(vm.quantity, 2);
  });

  test('a later pickup pushes the return date forward', () async {
    final vm = build(() async => _fleet({'Black': 1}));
    await vm.setReturnDate(day1);
    await vm.setPickupDate(day3, last: last);
    expect(vm.returnDate, day3.add(const Duration(days: 1)));
  });

  test('a failed check blocks continuing with its message', () async {
    final vm = build(() async => throw Exception('down'));
    await vm.setPickupDate(day1, last: last);
    await vm.setReturnDate(day3);
    vm
      ..pickupLocation = here
      ..dropoffLocation = here;
    expect(vm.availabilityError, isNotNull);
    expect(vm.problem(), vm.availabilityError);
  });

  test('an older answer never overwrites a newer one', () async {
    final slow = Completer<FleetAvailability>();
    var calls = 0;
    final vm = build(
      () => ++calls == 1 ? slow.future : Future.value(_fleet({'New': 1})),
    );
    await vm.setPickupDate(day1, last: last);
    final first = vm.setReturnDate(day3);
    await vm.refreshAvailability();
    slow.complete(_fleet({'Old': 9}));
    await first;
    expect(vm.priority, ['New']);
  });

  test('builds the rental once everything is chosen', () async {
    final vm = build(() async => _fleet({'Black': 2}));
    await vm.setPickupDate(day1, last: last);
    await vm.setReturnDate(day3);
    expect(vm.problem(), isNotNull); // no places yet
    vm
      ..pickupLocation = here
      ..dropoffLocation = here;
    expect(vm.problem(), isNull);
    final rental = vm.rental();
    expect(rental.carId, 'c1');
    expect(rental.pricePerDay, 100);
    expect(rental.colorPreferences, ['Black']);
  });
}
