import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/booking_repository.dart';
import 'package:gulflimousine_travel/data/car_repository.dart';
import 'package:gulflimousine_travel/data/payment_repository.dart';
import 'package:gulflimousine_travel/data/user_repository.dart';
import 'package:gulflimousine_travel/features/admin/view_models/admin_dashboard_view_model.dart';

AdminDashboardViewModel _vm(FakeFirebaseFirestore db) {
  final vm = AdminDashboardViewModel(
    bookings: BookingRepository(db),
    cars: CarRepository(db),
    users: UserRepository(db),
    payments: PaymentRepository(db),
    now: () => DateTime(2026, 3, 15),
  );
  addTearDown(vm.dispose);
  return vm;
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  test('everything is null until the first snapshots arrive', () {
    final vm = _vm(FakeFirebaseFirestore());
    expect(vm.bookingCount, isNull);
    expect(vm.carCount, isNull);
    expect(vm.userCount, isNull);
    expect(vm.revenuePaid, isNull);
    expect(vm.statusCounts, isNull);
    expect(vm.fleet, isNull);
    expect(vm.monthlyBookings, isNull);
    expect(vm.monthlyRevenue, isNull);
    expect(vm.recentBookings, isNull);
  });

  test(
    'computes the stat grid, charts and lists from one listener each',
    () async {
      final db = FakeFirebaseFirestore();
      final march = Timestamp.fromDate(DateTime(2026, 3, 2));
      await db.collection('bookings').doc('a').set({
        'status': 'confirmed',
        'createdAt': march,
        'kmAllowance': {'extraKmChargeEgp': 200, 'extraKm': 10},
        'extraKmPaymentStatus': 'pending',
      });
      await db.collection('bookings').doc('b').set({
        'status': 'confirmed',
        'createdAt': march,
        'kmAllowance': {'extraKmChargeEgp': 50},
        'extraKmPaymentStatus': 'paid',
      });
      await db.collection('bookings').doc('c').set({'status': 'cancelled'});
      await db.collection('cars').doc('1').set({'available': true});
      await db.collection('cars').doc('2').set({'available': false});
      await db.collection('cars').doc('3').set({});
      await db.collection('users').doc('u').set({'name': 'Mona'});
      await db.collection('payments').doc('p1').set({
        'status': 'paid',
        'amount': 300,
        'payment_date': march,
      });
      await db.collection('payments').doc('p2').set({
        'status': 'pending',
        'amount': 80,
        'payment_date': march,
      });

      final vm = _vm(db);
      await _settle();

      expect(vm.bookingCount, 3);
      expect(vm.carCount, 3);
      expect(vm.userCount, 1);
      expect(vm.revenuePaid, 300);
      expect(vm.extraKm.pendingCount, 1);
      expect(vm.extraKm.pendingAmount, 200);
      expect(vm.extraKm.paidAmount, 50);
      expect(vm.pendingExtraKm.map((d) => d.id), ['a']);
      expect(vm.statusCounts!.map((e) => (e.key, e.value)), [
        ('confirmed', 2),
        ('cancelled', 1),
      ]);
      expect(vm.fleet, (available: 1, unavailable: 2));
      expect(vm.monthlyBookings!.length, 6);
      expect(vm.monthlyBookings![DateTime(2026, 3)], 2);
      expect(vm.monthlyRevenue![DateTime(2026, 3)], 380);
      expect(vm.recentBookings!.map((d) => d.id).toSet(), {'a', 'b', 'c'});
    },
  );

  test(
    'a failed listener shows empty values instead of loading forever',
    () async {
      final failing =
          StreamController<QuerySnapshot<Map<String, dynamic>>>.broadcast();
      final vm = AdminDashboardViewModel(
        bookings: _FailingBookings(failing.stream),
        cars: CarRepository(FakeFirebaseFirestore()),
        users: UserRepository(FakeFirebaseFirestore()),
        payments: PaymentRepository(FakeFirebaseFirestore()),
      );
      addTearDown(vm.dispose);
      failing.addError('denied');
      await _settle();
      expect(vm.bookingCount, 0);
      expect(vm.statusCounts, isEmpty);
      expect(vm.recentBookings, isEmpty);
      await failing.close();
    },
  );
}

class _FailingBookings extends BookingRepository {
  _FailingBookings(this._stream) : super(FakeFirebaseFirestore());
  final Stream<QuerySnapshot<Map<String, dynamic>>> _stream;

  @override
  Stream<QuerySnapshot<Map<String, dynamic>>> watchAll() => _stream;

  @override
  Stream<QuerySnapshot<Map<String, dynamic>>> watchNewest({
    required int limit,
  }) => _stream;
}
