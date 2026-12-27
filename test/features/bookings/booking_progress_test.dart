import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/bookings/utils/booking_progress.dart';

void main() {
  final now = DateTime(2026, 5, 10, 12);
  BookingProgress booking(Map<String, dynamic> data) =>
      BookingProgress(data, now: now);

  test('a new booking can be signed for, filmed and cancelled', () {
    final progress = booking({});
    expect(progress.status, 'pending');
    expect(progress.canSignAgreement, isTrue);
    expect(progress.canRecordPickupKm, isFalse);
    expect(progress.canRecordPickupVideo, isTrue);
    expect(progress.canCancel, isTrue);
    expect(progress.canReview, isFalse);
  });

  test('pickup km waits for the signed agreement', () {
    final progress = booking({
      'status': 'confirmed',
      'agreement': {'isSigned': true},
    });
    expect(progress.canSignAgreement, isFalse);
    expect(progress.canRecordPickupKm, isTrue);
  });

  test('while the car is out, only the return can be recorded', () {
    final progress = booking({
      'status': 'confirmed',
      'tripStatus': 'in_progress',
      'agreement': {'isSigned': true},
      'odometer': {'startKm': 1000},
      'pickupVideo': {'url': 'x'},
    });
    expect(progress.canRecordPickupKm, isFalse);
    expect(progress.canRecordPickupVideo, isFalse);
    expect(progress.canRecordReturnKm, isTrue);
    expect(progress.canRecordReturnVideo, isTrue);
  });

  test('a booking cannot be cancelled once its pickup time has passed', () {
    bool canCancel(DateTime pickup, {String status = 'confirmed'}) =>
        booking({'status': status, 'pickupDate': Timestamp.fromDate(pickup)})
            .canCancel;

    expect(canCancel(now.add(const Duration(hours: 1))), isTrue);
    expect(canCancel(now.subtract(const Duration(hours: 1))), isFalse);
    expect(
      canCancel(now.add(const Duration(days: 1)), status: 'completed'),
      isFalse,
    );
  });

  test('tracking needs a chauffeur and a trip that is not over', () {
    bool canTrack(Map<String, dynamic> data) =>
        booking({'status': 'confirmed', ...data}).canTrack;

    expect(canTrack({}), isFalse);
    expect(canTrack({'chauffeurId': 'c'}), isTrue);
    expect(canTrack({'chauffeurId': 'c', 'tripStatus': 'completed'}), isFalse);
    expect(canTrack({'chauffeurId': 'c', 'status': 'cancelled'}), isFalse);
  });

  test('only an unpaid online booking can be paid', () {
    bool canPay(String method, String paid, {String status = 'pending'}) =>
        booking({
          'payment_method': method,
          'payment_status': paid,
          'status': status,
        }).canPayOnline;

    expect(canPay('paymob', 'unpaid'), isTrue);
    expect(canPay('paymob', 'failed'), isTrue);
    expect(canPay('paymob', 'paid'), isFalse);
    expect(canPay('cash', 'unpaid'), isFalse);
    expect(canPay('paymob', 'unpaid', status: 'cancelled'), isFalse);
  });

  test('extra kilometres count only above zero', () {
    final none = booking({
      'kmAllowance': {'extraKm': 0, 'extraKmChargeEgp': 0},
    });
    expect((none.extraKm, none.extraKmCharge), (null, null));

    final some = booking({
      'kmAllowance': {'extraKm': 20, 'extraKmChargeEgp': 100},
    });
    expect((some.extraKm, some.extraKmCharge), (20, 100.0));
  });

  test('a finished booking is reviewed once', () {
    expect(booking({'status': 'completed'}).canReview, isTrue);
    expect(
      booking({'status': 'completed', 'reviewed': true}).canReview,
      isFalse,
    );
  });
}
