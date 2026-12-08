import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../data/inbox_repository.dart';
import '../../../core/l10n/notification_text.dart';
import '../../../data/models/geo_location.dart';
import '../../../core/errors/best_effort.dart';
import '../../bookings/services/booking_access.dart';

/// A trip in progress: chauffeur and status notifications, live GPS
/// position with the geofence check, and the remote engine kill-switch.
class TripService {
  static final _firestore = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  /// Tells the customer a chauffeur was assigned to their booking.
  static Future<void> notifyChauffeurAssigned({
    required String userId,
    required String bookingId,
    required String chauffeurName,
  }) => InboxRepository.instance.notifyUser(
    userId: userId,
    title: 'Chauffeur assigned',
    body: '$chauffeurName will drive your trip. Track from My Bookings.',
    type: 'chauffeur_assigned',
    bookingId: bookingId,
    i18n: notificationI18n('nChauffeurAssigned', 'nChauffeurAssignedBody', {
      'name': chauffeurName,
    }),
  );

  /// Tells the customer their trip moved to [tripStatus].
  static Future<void> notifyTripStatusChanged({
    required String userId,
    required String bookingId,
    required String tripStatus,
  }) => InboxRepository.instance.notifyUser(
    userId: userId,
    title: 'Trip update',
    body: 'Your trip is now ${tripStatus.replaceAll('_', ' ')}.',
    type: 'trip_$tripStatus',
    bookingId: bookingId,
    i18n: notificationI18n('nTripUpdate', 'nTripUpdateBody', {
      'tripStatus': tripStatus,
    }),
  );

  static Future<void> updateLiveLocation({
    required String bookingId,
    required double lat,
    required double lng,
  }) async {
    final bookingRef = _firestore.collection('bookings').doc(bookingId);

    final outside =
        _calculateDistance(
          lat,
          lng,
          GeoLocation.cairoLat,
          GeoLocation.cairoLng,
        ) >
        GeoLocation.geofenceRadiusKm;
    // Alert only when the car crosses out of the zone, not on every update
    // while it stays outside; `outsideGeofence` remembers the last state.
    final wasOutside =
        (await bookingRef.get()).data()?['outsideGeofence'] == true;

    await bookingRef.update({
      'liveLocation': {
        'lat': lat,
        'lng': lng,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      'outsideGeofence': outside,
    });

    if (outside && !wasOutside) {
      await InboxRepository.instance.notifyAdmins(
        title: 'Geofence Breach!',
        body: 'Booking $bookingId has moved outside the 100km safe zone.',
        type: 'geofence_breach',
        bookingId: bookingId,
      );
    }
  }

  static double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const p = math.pi / 180;
    final a =
        0.5 -
        math.cos((lat2 - lat1) * p) / 2 +
        math.cos(lat1 * p) *
            math.cos(lat2 * p) *
            (1 - math.cos((lon2 - lon1) * p)) /
            2;
    return 12742 * math.asin(math.sqrt(a)); // 2 * Earth radius (km)
  }

  static Future<void> toggleImmobilization({
    required String bookingId,
    required bool immobilized,
  }) async {
    await requireAdmin();
    await _firestore.collection('bookings').doc(bookingId).update({
      'security': {
        'isImmobilized': immobilized,
        'immobilizedAt': immobilized ? FieldValue.serverTimestamp() : null,
        'lastCommandBy': _auth.currentUser?.uid,
      },
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final doc = await _firestore.collection('bookings').doc(bookingId).get();
    final userId = doc.data()?['userId']?.toString() ?? '';
    // The lock is already saved: a failed notification must not report the
    // command as failed (bookings entered by an admin may have no userId).
    if (userId.isEmpty) return;
    await bestEffort(
      InboxRepository.instance.notifyUser(
        userId: userId,
        title: immobilized ? 'Vehicle Immobilized' : 'Vehicle Restored',
        body: immobilized
            ? 'Your vehicle has been remotely locked for security reasons. Contact support.'
            : 'Your vehicle access has been restored.',
        type: 'security_alert',
        bookingId: bookingId,
        i18n: immobilized
            ? notificationI18n('nImmobilized', 'nImmobilizedBody')
            : notificationI18n('nRestored', 'nRestoredBody'),
      ),
    );
  }
}
