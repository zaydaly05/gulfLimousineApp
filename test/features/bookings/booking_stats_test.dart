import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/bookings/utils/booking_stats.dart';

void main() {
  final now = DateTime(2026, 3, 15);

  test('lastMonths gives the first day of each month, oldest first', () {
    expect(lastMonths(now, 4), [
      DateTime(2025, 12),
      DateTime(2026, 1),
      DateTime(2026, 2),
      DateTime(2026, 3),
    ]);
  });

  test('bookingsPerMonth falls back from createdAt to pickup and start', () {
    final counts = bookingsPerMonth(
      [
        {'createdAt': Timestamp.fromDate(DateTime(2026, 3, 2))},
        {'pickupDate': Timestamp.fromDate(DateTime(2026, 3, 9))},
        {'startDate': Timestamp.fromDate(DateTime(2026, 1, 9))},
        {'createdAt': Timestamp.fromDate(DateTime(2025, 1, 9))},
        {'status': 'no date'},
      ],
      now: now,
      months: 3,
    );
    expect(counts, {
      DateTime(2026, 1): 1,
      DateTime(2026, 2): 0,
      DateTime(2026, 3): 2,
    });
  });

  test('revenuePerMonth sums amounts by payment date', () {
    final sums = revenuePerMonth(
      [
        {
          'payment_date': Timestamp.fromDate(DateTime(2026, 2, 1)),
          'amount': 100,
        },
        {
          'payment_date': Timestamp.fromDate(DateTime(2026, 2, 9)),
          'amount': 50.5,
        },
        {
          'payment_date': Timestamp.fromDate(DateTime(2026, 3, 1)),
          'amount': 'x',
        },
        {'amount': 70},
      ],
      now: now,
      months: 2,
    );
    expect(sums, {DateTime(2026, 2): 150.5, DateTime(2026, 3): 0.0});
  });

  test('countByStatus lower-cases and uses the fallback for missing', () {
    expect(
      countByStatus([
        {'status': 'Paid'},
        {'status': 'paid'},
        {},
      ], fallback: 'pending'),
      {'paid': 2, 'pending': 1},
    );
  });

  test('paidRevenue sums only paid numeric amounts', () {
    expect(
      paidRevenue([
        {'status': 'paid', 'amount': 100},
        {'status': 'paid', 'amount': '9'},
        {'status': 'pending', 'amount': 40},
      ]),
      100,
    );
  });
}
