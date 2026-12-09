import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/booking_repository.dart';
import 'package:gulflimousine_travel/data/car_repository.dart';
import 'package:gulflimousine_travel/features/home/view_models/customer_dashboard_view_model.dart';

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeFirebaseFirestore db;

  setUp(() async {
    db = FakeFirebaseFirestore();
    for (var day = 1; day <= 6; day++) {
      await db.collection('bookings').doc('mine$day').set({
        'userId': 'u1',
        'status': day == 1 ? 'Cancelled' : 'confirmed',
        'createdAt': Timestamp.fromDate(DateTime(2026, 3, day)),
      });
    }
    await db.collection('bookings').doc('theirs').set({
      'userId': 'u2',
      'user_email': 'old@example.com',
      'createdAt': Timestamp.fromDate(DateTime(2026, 3, 9)),
    });
    await db.collection('cars').doc('a').set({'available': true});
    await db.collection('cars').doc('b').set({'available': false});
  });

  CustomerDashboardViewModel vmFor({String? userId, String email = ''}) {
    final vm = CustomerDashboardViewModel(
      userId: userId,
      email: email,
      bookings: BookingRepository(db),
      cars: CarRepository(db),
      favoriteIds: Stream.value({'a', 'b', 'c'}),
      now: () => DateTime(2026, 3, 15),
    );
    addTearDown(vm.dispose);
    return vm;
  }

  test(
    'one bookings listener feeds the count, recent list and charts',
    () async {
      final vm = vmFor(userId: 'u1');
      expect(vm.bookingCount, isNull);
      expect(vm.recentBookings, isNull);
      await _settle();

      expect(vm.canSeeBookings, isTrue);
      expect(vm.bookingCount, 6);
      expect(vm.favoriteCount, 3);
      expect(vm.availableCarCount, 1);
      expect(vm.recentBookings!.map((d) => d.id), [
        'mine6',
        'mine5',
        'mine4',
        'mine3',
        'mine2',
      ]);
      expect(vm.statusCounts, {'cancelled': 1, 'confirmed': 5});
      expect(vm.monthlyBookings!.keys.length, 4);
      expect(vm.monthlyBookings![DateTime(2026, 3)], 6);
    },
  );

  test('falls back to email when there is no account id', () async {
    final vm = vmFor(email: 'old@example.com');
    await _settle();
    expect(vm.recentBookings!.map((d) => d.id), ['theirs']);
  });

  test('with neither id nor email there are no bookings to show', () async {
    final vm = vmFor();
    await _settle();
    expect(vm.canSeeBookings, isFalse);
    expect(vm.bookingCount, 0);
  });

  test('a failed count shows 0 instead of loading forever', () async {
    final vm = CustomerDashboardViewModel(
      userId: 'u1',
      email: '',
      bookings: BookingRepository(db),
      cars: CarRepository(db),
      favoriteIds: Stream.error('denied'),
    );
    addTearDown(vm.dispose);
    await _settle();
    expect(vm.favoriteCount, 0);
  });
}
