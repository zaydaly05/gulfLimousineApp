import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/errors/best_effort.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/l10n/notification_text.dart';
import '../../../core/services/payments_server_client.dart';
import '../../../data/inbox_repository.dart';
import '../../bookings/services/booking_access.dart';

/// The handover checks around a rental: pickup and return odometer
/// readings, condition videos, and settling the extra-km charge.
class RentalInspectionService {
  static final _firestore = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  static Future<void> recordStartKm({
    required String bookingId,
    required int km,
    required String photoUrl,
    required String photoPublicId,
  }) async {
    final (:user, :ref, :data) = await loadOwnedBooking(bookingId);

    final status = (data['status'] ?? '').toString().toLowerCase();
    if (status == 'cancelled' || status == 'completed') {
      throw Exception(tr('cannotRecordKm'));
    }

    final existing = data['odometer'];
    if (existing is Map && existing['startKm'] != null) {
      throw Exception(tr('pickupKmAlready'));
    }

    final carId = data['car_id']?.toString() ?? data['carId']?.toString();

    await ref.update({
      'odometer': {
        'startKm': km,
        'startPhotoUrl': photoUrl,
        'startPhotoPublicId': photoPublicId,
        'startCapturedAt': FieldValue.serverTimestamp(),
        'startCapturedBy': user.uid,
      },
      'tripStatus': 'in_progress',
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await _updateCarOdometer(carId, km);

    await bestEffort(
      InboxRepository.instance.notifyAdmins(
        title: tr('pickupKmRecorded'),
        body:
            '${data['carName'] ?? data['car_name'] ?? 'Car'} pickup at $km km',
        type: 'odometer_start',
        bookingId: bookingId,
      ),
    );
  }

  /// Records the return km and closes the rental through payments_server
  /// (/api/end-trip). The server computes the extra-km bill
  /// (the app's KmBillingService formula), completes the booking, writes the
  /// extra-km payment record and sends the notifications in one
  /// transaction. Throws [ServerException] with a message to show.
  static Future<void> recordEndKmAndFinalize({
    required String bookingId,
    required int km,
    required String photoUrl,
    required String photoPublicId,
  }) async {
    await PaymentsServerClient.post('/api/end-trip', {
      'bookingId': bookingId,
      'endKm': km,
      'photoUrl': photoUrl,
      'photoPublicId': photoPublicId,
    });
  }

  static Future<void> recordConditionVideo({
    required String bookingId,
    required String videoUrl,
    required String videoPublicId,
    required bool isPickup,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception(tr('notSignedIn'));

    final ref = _firestore.collection('bookings').doc(bookingId);
    final field = isPickup ? 'pickupVideo' : 'returnVideo';

    await ref.update({
      field: {
        'url': videoUrl,
        'publicId': videoPublicId,
        'capturedAt': FieldValue.serverTimestamp(),
        'capturedBy': user.uid,
      },
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await bestEffort(
      InboxRepository.instance.notifyAdmins(
        title: isPickup ? 'Pickup video uploaded' : 'Return video uploaded',
        body: 'A condition video for booking $bookingId has been uploaded.',
        type: isPickup ? 'video_pickup' : 'video_return',
        bookingId: bookingId,
      ),
    );
  }

  /// Best effort: keeps the car's current odometer in step with bookings.
  static Future<void> _updateCarOdometer(String? carId, int km) async {
    if (carId == null || carId.isEmpty) return;
    await bestEffort(
      _firestore.collection('cars').doc(carId).update({'current_odometer': km}),
    );
  }

  /// Admin marks extra km charge as paid or pending.
  static Future<void> setExtraKmPaymentStatus({
    required String bookingId,
    required bool paid,
  }) async {
    await requireAdmin();

    final ref = _firestore.collection('bookings').doc(bookingId);
    final doc = await ref.get();
    if (!doc.exists) throw Exception(tr('bookingNotFound'));

    final data = doc.data()!;
    final status = paid ? 'paid' : 'pending';
    final user = _auth.currentUser!;

    await ref.update({
      'extraKmPaymentStatus': status,
      if (paid) ...{
        'extraKmPaidAt': FieldValue.serverTimestamp(),
        'extraKmApprovedBy': user.uid,
      },
      if (!paid) ...{
        'extraKmPaidAt': FieldValue.delete(),
        'extraKmApprovedBy': FieldValue.delete(),
      },
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final payments = await _firestore
        .collection('payments')
        .where('booking_id', isEqualTo: bookingId)
        .get();

    await Future.wait([
      for (final payment in payments.docs)
        if ((payment.data()['method'] ?? '').toString() == 'extra_km')
          payment.reference.update({
            'status': status,
            if (paid) 'paid_at': FieldValue.serverTimestamp(),
            if (!paid) 'paid_at': FieldValue.delete(),
          }),
    ]);

    final userId = data['userId']?.toString();
    if (userId != null && userId.isNotEmpty) {
      final km = data['kmAllowance'];
      final charge = km is Map ? km['extraKmChargeEgp'] : null;
      final amount = (charge is num ? charge.toDouble() : 0.0).toStringAsFixed(
        0,
      );
      await bestEffort(
        InboxRepository.instance.notifyUser(
          userId: userId,
          title: paid
              ? 'Extra km payment confirmed'
              : 'Extra km payment pending',
          body: paid
              ? 'Your extra km charge of EGP $amount is marked as paid.'
              : 'Your extra km charge of EGP $amount is pending payment.',
          type: paid ? 'extra_km_paid' : 'extra_km_pending',
          bookingId: bookingId,
          i18n: paid
              ? notificationI18n('nExtraKmPaid', 'nExtraKmPaidBody', {
                  'amount': amount,
                })
              : notificationI18n('nExtraKmPending', 'nExtraKmPendingBody', {
                  'amount': amount,
                }),
        ),
      );
    }
  }
}
