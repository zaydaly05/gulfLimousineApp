import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/bookings/models/booking.dart';

void main() {
  test('reads the fields the admin card shows', () {
    final b = Booking('b1', {
      'status': 'confirmed',
      'userName': 'Mona',
      'user_email': 'mona@example.com',
      'phone': '+20100',
      'pickupLocation': {'address': 'Airport'},
      'dropoffLocation': {'address': ''},
      'chauffeurName': 'Ali',
      'tripStatus': 'in_progress',
      'total_amount': 1500,
    });
    expect(b.id, 'b1');
    expect(b.status, 'confirmed');
    expect(b.customerName, 'Mona');
    expect(b.email, 'mona@example.com');
    expect(b.phone, '+20100');
    expect(b.pickupAddress, 'Airport');
    expect(b.dropoffAddress, isEmpty);
    expect(b.chauffeurName, 'Ali');
    expect(b.isTripLive, isTrue);
    expect(b.total, 1500);
  });

  test('missing fields fall back instead of throwing', () {
    final b = Booking('b2', const {});
    expect(b.status, 'pending');
    expect(b.email, isEmpty);
    expect(b.pickupAddress, isEmpty);
    expect(b.total, isNull);
    expect(b.isTripLive, isFalse);
    expect(b.hasConditionVideos, isFalse);
    expect(b.finalTotalAfterReturn, isNull);
  });

  test('final total shows only once the return km is in and it differs', () {
    Booking with_(Map<String, dynamic> extra) =>
        Booking('b', {'total_amount': 1000, ...extra});
    expect(with_({'final_amount': 1200}).finalTotalAfterReturn, isNull);
    expect(
      with_({
        'final_amount': 1200,
        'odometer': {'endKm': 900},
      }).finalTotalAfterReturn,
      1200,
    );
    expect(
      with_({
        'final_amount': 1000,
        'odometer': {'endKm': 900},
      }).finalTotalAfterReturn,
      isNull,
    );
  });

  test('a non-number amount is ignored rather than crashing the list', () {
    expect(Booking('b', const {'total_amount': 'n/a'}).total, isNull);
  });

  test('createdAt is read as a date', () {
    final b = Booking('b', {'createdAt': Timestamp.fromDate(DateTime(2026))});
    expect(b.createdAt, DateTime(2026));
  });
}
