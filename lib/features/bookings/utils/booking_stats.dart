import '../../../data/firestore_repository.dart';
import 'booking_fields.dart';

/// The first day of each of the last [count] months, oldest first.
List<DateTime> lastMonths(DateTime now, int count) => [
  for (var i = count - 1; i >= 0; i--) DateTime(now.year, now.month - i),
];

/// Totals per month over the last [months] months: each record adds
/// [valueOf] to the month of [dateOf]. Records outside the range, or
/// without a date, are left out.
Map<DateTime, T> _perMonth<T extends num>(
  Iterable<Json> records, {
  required DateTime now,
  required int months,
  required T zero,
  required DateTime? Function(Json) dateOf,
  required T Function(Json) valueOf,
}) {
  final totals = {for (final m in lastMonths(now, months)) m: zero};
  for (final data in records) {
    final date = dateOf(data);
    if (date == null) continue;
    final key = DateTime(date.year, date.month);
    final current = totals[key];
    if (current != null) totals[key] = (current + valueOf(data)) as T;
  }
  return totals;
}

/// Bookings per month, dated by creation, else pickup, else start.
Map<DateTime, int> bookingsPerMonth(
  Iterable<Json> bookings, {
  required DateTime now,
  required int months,
}) => _perMonth(
  bookings,
  now: now,
  months: months,
  zero: 0,
  dateOf: (d) =>
      parseFirestoreDate(d['createdAt']) ??
      parseFirestoreDate(d['pickupDate']) ??
      parseFirestoreDate(d['startDate']),
  valueOf: (_) => 1,
);

/// Payment amounts per month, by payment date, whatever their status.
Map<DateTime, double> revenuePerMonth(
  Iterable<Json> payments, {
  required DateTime now,
  required int months,
}) => _perMonth(
  payments,
  now: now,
  months: months,
  zero: 0.0,
  dateOf: (d) => parseFirestoreDate(d['payment_date']),
  valueOf: (d) => switch (d['amount']) {
    final num n => n.toDouble(),
    _ => 0.0,
  },
);

/// How many records have each (lower-cased) status, in first-seen order.
Map<String, int> countByStatus(
  Iterable<Json> records, {
  required String fallback,
}) {
  final counts = <String, int>{};
  for (final data in records) {
    final status = (data['status'] ?? fallback).toString().toLowerCase();
    counts[status] = (counts[status] ?? 0) + 1;
  }
  return counts;
}

/// The sum of payments whose status is `paid`.
double paidRevenue(Iterable<Json> payments) => payments.fold(0, (sum, d) {
  final amount = d['amount'];
  if ((d['status'] ?? '').toString() != 'paid' || amount is! num) return sum;
  return sum + amount.toDouble();
});
