import '../../../data/models/geo_location.dart';
import 'booking_fields.dart';

/// Reads one booking document and answers what its customer can see and do
/// next, so the booking card only has to draw the answers.
class BookingProgress {
  BookingProgress(this.data, {DateTime? now}) : _now = now ?? DateTime.now();

  final Map<String, dynamic> data;
  final DateTime _now;

  String get status => (data['status'] ?? 'pending').toString();

  /// Set while the car is out; the booking [status] never says so.
  String get tripStatus => (data['tripStatus'] ?? '').toString();

  bool get _isOpen => status == 'pending' || status == 'confirmed';
  bool get _isCancelled => status == 'cancelled';

  Object? get _pickupDate => data['pickupDate'] ?? data['startDate'];
  String get pickupLabel => formatBookingDate(_pickupDate);
  String get returnLabel => formatBookingDate(data['returnDate']);

  late final GeoLocation? pickupLocation = GeoLocation.tryParse(
    data['pickupLocation'],
  );
  late final GeoLocation? dropoffLocation = GeoLocation.tryParse(
    data['dropoffLocation'],
  );

  // Chauffeur

  bool get hasChauffeur => _text('chauffeurId').isNotEmpty;
  String get chauffeurName => _text('chauffeurName');
  String get chauffeurPhone => _text('chauffeurPhone');
  bool get canContactChauffeur => hasChauffeur && chauffeurPhone.isNotEmpty;

  String _text(String field) => (data[field] ?? '').toString();

  // Payment

  /// Translation key for a payment that still needs attention, or null
  /// when it's settled (paid) or simply due at pickup (cash).
  String? get paymentStatusKey => switch (data['payment_status']) {
    'awaiting_verification' => 'paymentAwaitingCheck',
    'rejected' => 'paymentRejected',
    'unpaid' => 'paymentUnpaid',
    'failed' => 'paymentFailed',
    _ => null,
  };

  /// An online (Paymob) booking whose payment hasn't gone through yet.
  bool get canPayOnline =>
      data['payment_method'] == 'paymob' &&
      (data['payment_status'] == 'unpaid' ||
          data['payment_status'] == 'failed') &&
      data['status'] == 'pending';

  // Mileage

  Object? get startKm => _inMap('odometer', 'startKm');
  Object? get endKm => _inMap('odometer', 'endKm');
  int? get drivenKm => _km('drivenKm');
  int? get allowedKm => _km('allowedKm');

  /// Kilometres over the allowance, or null when there are none.
  int? get extraKm => switch (_km('extraKm')) {
    final km? when km > 0 => km,
    _ => null,
  };

  /// What [extraKm] costs, or null when it costs nothing.
  double? get extraKmCharge =>
      switch ((_inMap('kmAllowance', 'extraKmChargeEgp') as num?)?.toDouble()) {
        final charge? when charge > 0 => charge,
        _ => null,
      };

  int? _km(String field) => (_inMap('kmAllowance', field) as num?)?.toInt();

  Object? _inMap(String field, String key) {
    final map = data[field];
    return map is Map ? map[key] : null;
  }

  // Handover and return

  bool get isAgreementSigned => _inMap('agreement', 'isSigned') == true;
  bool get hasPickupVideo => data['pickupVideo'] != null;
  bool get hasReturnVideo => data['returnVideo'] != null;

  bool get _awaitsPickup => startKm == null && _isOpen;
  bool get canSignAgreement => _awaitsPickup && !isAgreementSigned;
  bool get canRecordPickupKm => _awaitsPickup && isAgreementSigned;
  bool get canRecordReturnKm =>
      startKm != null && endKm == null && !_isCancelled;
  bool get canRecordPickupVideo => !hasPickupVideo && _isOpen;

  bool get canRecordReturnVideo =>
      startKm != null &&
      !hasReturnVideo &&
      !_isCancelled &&
      tripStatus == 'in_progress';

  // Everything else

  /// Same rule as BookingService.cancelBooking, so the button isn't offered
  /// only to fail once the pickup time has passed.
  bool get canCancel {
    final pickup = parseFirestoreDate(_pickupDate);
    return _isOpen && (pickup == null || !pickup.isBefore(_now));
  }

  bool get canTrack =>
      hasChauffeur &&
      !_isCancelled &&
      tripStatus != 'completed' &&
      tripStatus != 'cancelled';

  bool get canReview => status == 'completed' && data['reviewed'] != true;
}
