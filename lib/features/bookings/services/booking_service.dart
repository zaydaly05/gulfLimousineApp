import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../data/models/geo_location.dart';
import '../utils/booking_fields.dart';
import '../../../core/services/payments_server_client.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/l10n/notification_text.dart';
import '../../../data/inbox_repository.dart';
import '../../../core/errors/best_effort.dart';
import 'booking_access.dart';

class RentalDetails {
  final String carId;
  final String carName;
  final String brand;
  final double pricePerDay;
  final DateTime pickupDate;
  final DateTime returnDate;
  final int days;
  final GeoLocation? pickupLocation;
  final GeoLocation? dropoffLocation;

  /// How many cars of this model.
  final int quantity;

  /// Colours in the customer's order of preference; the server assigns
  /// cars from the first one with free cars, then the next.
  final List<String> colorPreferences;

  const RentalDetails({
    required this.carId,
    required this.carName,
    required this.brand,
    required this.pricePerDay,
    required this.pickupDate,
    required this.returnDate,
    required this.days,
    this.pickupLocation,
    this.dropoffLocation,
    this.quantity = 1,
    this.colorPreferences = const [],
  });

  double get totalAmount => pricePerDay * days * quantity;

  Map<String, dynamic> toMap() => {
    'carId': carId,
    'carName': carName,
    'brand': brand,
    'pricePerDay': pricePerDay,
    'pickupDate': pickupDate.toIso8601String(),
    'returnDate': returnDate.toIso8601String(),
    'days': days,
    'totalAmount': totalAmount,
    'quantity': quantity,
    'colorPreferences': colorPreferences,
    if (pickupLocation != null) 'pickupLocation': pickupLocation!.toMap(),
    if (dropoffLocation != null) 'dropoffLocation': dropoffLocation!.toMap(),
  };

  factory RentalDetails.fromMap(Map<String, dynamic> map) {
    return RentalDetails(
      carId: map['carId'] as String,
      carName: map['carName'] as String,
      brand: map['brand'] as String? ?? '',
      pricePerDay: (map['pricePerDay'] as num).toDouble(),
      pickupDate: DateTime.parse(map['pickupDate'] as String),
      returnDate: DateTime.parse(map['returnDate'] as String),
      days: map['days'] as int,
      pickupLocation: GeoLocation.tryParse(map['pickupLocation']),
      dropoffLocation: GeoLocation.tryParse(map['dropoffLocation']),
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      colorPreferences: [
        for (final c in (map['colorPreferences'] as List? ?? const [])) '$c',
      ],
    );
  }
}

/// Free cars of one model for some dates, per colour.
class FleetAvailability {
  const FleetAvailability({required this.colors, required this.totalAvailable});

  final List<({String name, int total, int available})> colors;
  final int totalAvailable;

  /// Colours with a name (cars saved before colours have one unnamed).
  bool get hasColors => colors.any((c) => c.name.isNotEmpty);

  /// Free cars of colour [name]; 0 for a colour not in the fleet.
  int freeOf(String name) {
    for (final c in colors) {
      if (c.name == name) return c.available;
    }
    return 0;
  }

  factory FleetAvailability.fromJson(Map<String, dynamic> json) {
    final list = json['colors'] is List ? json['colors'] as List : const [];
    return FleetAvailability(
      colors: [
        for (final c in list)
          if (c is Map)
            (
              name: c['name']?.toString() ?? '',
              total: (c['total'] as num?)?.toInt() ?? 0,
              available: (c['available'] as num?)?.toInt() ?? 0,
            ),
      ],
      totalAvailable: (json['totalAvailable'] as num?)?.toInt() ?? 0,
    );
  }
}

class BookingService {
  static final _firestore = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  /// Creates the booking through payments_server (/api/book), which checks
  /// the fleet for the dates, assigns colours by [RentalDetails.colorPreferences],
  /// prices it and writes the booking and payment record in one
  /// transaction. Returns the new booking's id. Throws [ServerException]
  /// with a message to show (e.g. "Only 1 car is free on those dates").
  ///
  /// [paymentMethod]: 'cash' | 'instapay' | 'wallet' (transfer) | 'card' |
  /// 'paymob' (with [paymobMethod] 'card' or 'wallet').
  static Future<String> completeRental({
    required RentalDetails rental,
    required String paymentMethod,
    required String signatureUrl,
    String? paymobMethod,
    String? paymentReference,
    String? payerPhone,
  }) async {
    final body = await PaymentsServerClient.post('/api/book', {
      'carId': rental.carId,
      'pickupDay': dayString(rental.pickupDate),
      'returnDay': dayString(rental.returnDate),
      'quantity': rental.quantity,
      'colorPreferences': rental.colorPreferences,
      'pickupLocation': rental.pickupLocation?.toMap(),
      'dropoffLocation': rental.dropoffLocation?.toMap(),
      'signatureUrl': signatureUrl,
      'paymentMethod': paymentMethod,
      'paymobMethod': ?paymobMethod,
      'reference': ?paymentReference,
      'payerPhone': ?payerPhone,
    });
    final id = body['bookingId']?.toString() ?? '';
    if (id.isEmpty) throw ServerException(tr('bookingNotSaved'));
    return id;
  }

  /// Free cars of [carId] per colour for the dates (both days included).
  static Future<FleetAvailability> availability({
    required String carId,
    required DateTime pickup,
    required DateTime returnDate,
  }) async {
    final body = await PaymentsServerClient.post('/api/availability', {
      'carId': carId,
      'pickupDay': dayString(pickup),
      'returnDay': dayString(returnDate),
    });
    return FleetAvailability.fromJson(body);
  }

  /// The calendar day of [date] as "YYYY-MM-DD", the format the server uses.
  static String dayString(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  // Admin writes. Firestore rules restrict these to admins; the screens
  // build the field maps (aliases such as carName/car_name included).

  /// Creates a booking entered by an admin.
  static Future<void> adminCreateBooking(Map<String, dynamic> fields) =>
      _firestore.collection('bookings').add(fields);

  /// Updates the given booking fields as an admin.
  static Future<void> adminUpdateBooking(
    String bookingId,
    Map<String, dynamic> fields,
  ) => _firestore.collection('bookings').doc(bookingId).update(fields);

  /// Deletes a booking (admins only; customers cancel instead).
  static Future<void> deleteBooking(String bookingId) =>
      _firestore.collection('bookings').doc(bookingId).delete();

  /// Admin decision on an InstaPay or wallet transfer the customer reported.
  ///
  /// Confirming marks the payment paid and confirms the booking; rejecting
  /// marks both rejected so the customer can pay again or contact support.
  static Future<void> verifyManualPayment({
    required String paymentId,
    required String bookingId,
    required bool approved,
  }) async {
    final booking = _firestore.collection('bookings').doc(bookingId);
    final snapshot = await booking.get();
    final data = snapshot.data();
    if (data == null) throw Exception(tr('bookingNotFound'));

    final batch = _firestore.batch();
    batch.update(_firestore.collection('payments').doc(paymentId), {
      'status': approved ? 'paid' : 'rejected',
      'verifiedAt': FieldValue.serverTimestamp(),
    });
    batch.update(booking, {
      'payment_status': approved ? 'paid' : 'rejected',
      // Only a still-pending booking is confirmed; never resurrect a
      // cancelled one.
      if (approved && data['status'] == 'pending') 'status': 'confirmed',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();

    final userId = data['userId']?.toString() ?? '';
    if (userId.isEmpty) return;
    final car = (data['carName'] ?? data['car_name'] ?? 'car').toString();
    await bestEffort(
      InboxRepository.instance.notifyUser(
        userId: userId,
        title: approved ? 'Payment confirmed' : 'Payment not found',
        body: approved
            ? 'We received your payment. Your $car booking is confirmed.'
            : 'We could not find your transfer for the $car booking. '
                  'Please check the transaction ID or contact us.',
        type: approved ? 'payment_confirmed' : 'payment_rejected',
        bookingId: bookingId,
        i18n: approved
            ? notificationI18n('nPaymentConfirmed', 'nPaymentConfirmedBody', {
                'car': car,
              })
            : notificationI18n('nPaymentNotFound', 'nPaymentNotFoundBody', {
                'car': car,
              }),
      ),
    );
  }

  static Future<void> cancelBooking(String bookingId) async {
    final (:user, :ref, :data) = await loadOwnedBooking(bookingId);

    final status = (data['status'] ?? '').toString().toLowerCase();
    if (status != 'pending' && status != 'confirmed') {
      throw Exception(tr('onlyPendingCancel'));
    }

    // Older bookings may hold the date as an ISO string, or only startDate.
    final pickup = parseFirestoreDate(data['pickupDate'] ?? data['startDate']);
    if (pickup != null && pickup.isBefore(DateTime.now())) {
      throw Exception(tr('cannotCancelAfterPickup'));
    }

    await ref.update({
      'status': 'cancelled',
      'tripStatus': 'cancelled',
      'cancelledAt': FieldValue.serverTimestamp(),
    });

    await bestEffort(
      InboxRepository.instance.notifyUser(
        userId: user.uid,
        title: 'Booking cancelled',
        body:
            'Your booking for ${data['carName'] ?? data['car_name'] ?? 'car'} was cancelled.',
        type: 'booking_cancelled',
        bookingId: bookingId,
        i18n: notificationI18n('nBookingCancelled', 'nBookingCancelledBody', {
          'car': '${data['carName'] ?? data['car_name'] ?? ''}',
        }),
      ),
    );
  }

  static Future<void> signRentalAgreement({
    required String bookingId,
    required String signatureUrl,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception(tr('notSignedIn'));

    await _firestore.collection('bookings').doc(bookingId).update({
      'agreement': {
        'isSigned': true,
        'signedAt': FieldValue.serverTimestamp(),
        'signatureUrl': signatureUrl,
        'signedBy': user.uid,
      },
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Simulate sending email (in a real app, this triggers a Cloud Function)
    if (kDebugMode) debugPrint('Sending rental agreement copy to the user');
  }

  // Condition videos are deleted 3 days after the return date by the
  // `cleanupExpiredConditionVideos` scheduled Cloud Function (functions/).
}
