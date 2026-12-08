import '../../../data/models/fleet.dart';
import '../utils/booking_fields.dart';

/// A booking as the app reads it: typed, with the fallbacks for older
/// documents (`startDate`, `userName`/`customerName`, ...) in one place.
///
/// [data] stays available for widgets that still take the raw map.
class Booking {
  const Booking(this.id, this.data);

  final String id;
  final Map<String, dynamic> data;

  String get status => (data['status'] ?? 'pending').toString();
  String get carName => resolveBookingCar(data);
  String get customerName => resolveBookingName(data);
  String get email => _text('user_email');
  String get phone => _text('phone');
  String get chauffeurName => _text('chauffeurName');
  String get tripStatus => _text('tripStatus');
  bool get isTripLive => tripStatus == 'in_progress';

  DateTime? get createdAt => parseFirestoreDate(data['createdAt']);
  String get pickupText =>
      formatBookingDate(data['pickupDate'] ?? data['startDate']);
  String get returnText => formatBookingDate(data['returnDate']);
  String get pickupAddress => _address('pickupLocation');
  String get dropoffAddress => _address('dropoffLocation');

  /// "2 × Black, 1 × White" for multi-car bookings, else empty.
  String get fleetSummary => Fleet.bookingSummary(data);

  num? get total => _number('total_amount');

  /// The settled total once the return km is recorded, when it differs
  /// from the booked [total] (extra km); null otherwise.
  num? get finalTotalAfterReturn {
    final odometer = data['odometer'];
    final finalAmount = _number('final_amount');
    if (finalAmount == null || finalAmount == total) return null;
    if (odometer is! Map || odometer['endKm'] == null) return null;
    return finalAmount;
  }

  bool get hasExtraKmCharge => bookingHasExtraKmCharge(data);
  bool get hasConditionVideos =>
      data['pickupVideo'] != null || data['returnVideo'] != null;

  String _text(String key) => data[key]?.toString() ?? '';

  num? _number(String key) {
    final value = data[key];
    return value is num ? value : null;
  }

  String _address(String key) {
    final location = data[key];
    return location is Map ? (location['address'] ?? '').toString() : '';
  }
}
