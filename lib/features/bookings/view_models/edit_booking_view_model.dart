import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/mvvm/view_model.dart';
import '../../../data/car_repository.dart';
import '../../../data/chauffeur_repository.dart';
import '../../../data/models/geo_location.dart';
import '../../fleet/models/car.dart';
import '../../fleet/models/chauffeur.dart';
import '../../trips/services/trip_service.dart';
import '../services/booking_service.dart';
import '../utils/booking_fields.dart';
import '../utils/rental_dates.dart';

typedef NotifyAssigned = Future<void> Function({
  required String userId,
  required String bookingId,
  required String chauffeurName,
});

typedef NotifyTripStatus = Future<void> Function({
  required String userId,
  required String bookingId,
  required String tripStatus,
});

typedef SetImmobilized = Future<void> Function({
  required String bookingId,
  required bool immobilized,
});

/// Admin: change any part of a booking, assign its chauffeur and lock or
/// unlock the car.
class EditBookingViewModel extends ViewModel {
  EditBookingViewModel(
    this.bookingId,
    this.booking, {
    CarRepository? cars,
    ChauffeurRepository? chauffeurs,
    Future<void> Function(String id, Map<String, dynamic> fields)? update,
    NotifyAssigned? notifyAssigned,
    NotifyTripStatus? notifyStatus,
    SetImmobilized? setImmobilized,
  }) : _update = update ?? BookingService.adminUpdateBooking,
       _notifyAssigned = notifyAssigned ?? TripService.notifyChauffeurAssigned,
       _notifyStatus = notifyStatus ?? TripService.notifyTripStatusChanged,
       _setImmobilized = setImmobilized ?? TripService.toggleImmobilization {
    final data = booking;
    _carId = data['car_id']?.toString() ?? data['carId']?.toString();
    _carName = (data['carName'] ?? data['car_name'] ?? '').toString();
    _brand = (data['brand'] ?? '').toString();
    _pricePerDay = (data['price_per_day'] as num?)?.toDouble() ?? 0;
    _status = _known(data['status'], statuses);
    _tripStatus = _openedTripStatus = _known(data['tripStatus'], tripStatuses);
    _chauffeurId = data['chauffeurId']?.toString();
    _chauffeurName = (data['chauffeurName'] ?? '').toString();
    _chauffeurPhone = (data['chauffeurPhone'] ?? '').toString();
    _pickupPlace = GeoLocation.tryParse(data['pickupLocation']);
    _dropoffPlace = GeoLocation.tryParse(data['dropoffLocation']);
    _pickup = parseFirestoreDate(data['pickupDate'] ?? data['startDate']);
    _return = parseFirestoreDate(data['returnDate']);
    final security = data['security'];
    _immobilized = security is Map && security['isImmobilized'] == true;

    _subs
      ..add(
        (cars ?? CarRepository.instance).watchAll().listen((s) {
          _cars = [for (final d in s.docs) Car(d.id, d.data())];
          notifyListeners();
        }, onError: (Object _) {}),
      )
      ..add(
        (chauffeurs ?? ChauffeurRepository.instance).watchActive().listen((s) {
          _chauffeurs = [for (final d in s.docs) Chauffeur(d.id, d.data())];
          notifyListeners();
        }, onError: (Object _) {}),
      );
  }

  static const statuses = ['pending', 'confirmed', 'completed', 'cancelled'];
  static const tripStatuses = [
    'pending',
    'assigned',
    'en_route',
    'arrived',
    'in_progress',
    'completed',
    'cancelled',
  ];

  static String _known(Object? value, List<String> allowed) {
    final s = (value ?? 'pending').toString().toLowerCase();
    return allowed.contains(s) ? s : 'pending';
  }

  final String bookingId;

  /// The booking as it was opened.
  final Map<String, dynamic> booking;
  final Future<void> Function(String, Map<String, dynamic>) _update;
  final NotifyAssigned _notifyAssigned;
  final NotifyTripStatus _notifyStatus;
  final SetImmobilized _setImmobilized;
  final _subs = <StreamSubscription<Object?>>[];

  List<Car> _cars = const [];
  List<Chauffeur> _chauffeurs = const [];
  List<Car> get cars => _cars;
  List<Chauffeur> get chauffeurs => _chauffeurs;

  /// True once the car or dates change; until then the booking keeps the
  /// days and total it was created with, so a status change never
  /// re-prices a booking made under older rules or rates.
  bool _pricingChanged = false;

  String? _carId;
  String _carName = '';
  String _brand = '';
  double _pricePerDay = 0;
  String? get carId => _carId;
  String get carName => _carName;
  double get pricePerDay => _pricePerDay;

  void selectCar(String id) {
    final car = _cars.firstWhere((c) => c.id == id);
    _pricingChanged = true;
    _carId = id;
    _carName = car.data['name']?.toString() ?? tr('carFallback');
    _brand = car.brand;
    _pricePerDay = car.pricePerDay?.toDouble() ?? 0;
    notifyListeners();
  }

  late String _status;
  String get status => _status;
  set status(String value) {
    _status = value;
    notifyListeners();
  }

  late String _tripStatus;
  late final String _openedTripStatus;
  String get tripStatus => _tripStatus;
  set tripStatus(String value) {
    _tripStatus = value;
    notifyListeners();
  }

  String? _chauffeurId;
  String _chauffeurName = '';
  String _chauffeurPhone = '';
  String? get chauffeurId => _chauffeurId;
  String get chauffeurName => _chauffeurName;

  /// Assigns a chauffeur, or none for null. A pending trip becomes
  /// assigned, and an assigned one pending again when removed.
  void selectChauffeur(String? id) {
    if (id == null || id.isEmpty) {
      _chauffeurId = null;
      _chauffeurName = '';
      _chauffeurPhone = '';
      if (_tripStatus == 'assigned') _tripStatus = 'pending';
    } else {
      final c = _chauffeurs.firstWhere((c) => c.id == id);
      _chauffeurId = id;
      _chauffeurName = c.savedName;
      _chauffeurPhone = c.phone;
      if (_tripStatus == 'pending') _tripStatus = 'assigned';
    }
    notifyListeners();
  }

  GeoLocation? _pickupPlace;
  GeoLocation? _dropoffPlace;
  GeoLocation? get pickupLocation => _pickupPlace;
  GeoLocation? get dropoffLocation => _dropoffPlace;
  set pickupLocation(GeoLocation? place) {
    _pickupPlace = place;
    notifyListeners();
  }

  set dropoffLocation(GeoLocation? place) {
    _dropoffPlace = place;
    notifyListeners();
  }

  DateTime? _pickup;
  DateTime? _return;
  DateTime? get pickupDate => _pickup;
  DateTime? get returnDate => _return;

  /// A pickup after the return date moves the return to the next day.
  set pickupDate(DateTime? date) {
    _pricingChanged = true;
    _pickup = date;
    final back = _return;
    if (date != null && back != null && back.isBefore(date)) {
      _return = date.add(const Duration(days: 1));
    }
    notifyListeners();
  }

  set returnDate(DateTime? date) {
    _pricingChanged = true;
    _return = date;
    notifyListeners();
  }

  int get days {
    final stored = booking['days'];
    if (!_pricingChanged && stored is num) return stored.toInt();
    final (from, to) = (_pickup, _return);
    if (from == null || to == null) return 0;
    return RentalDates.rentalDays(from, to);
  }

  double get total {
    final stored = booking['total_amount'];
    if (!_pricingChanged && stored is num) return stored.toDouble();
    return _pricePerDay * days;
  }

  /// What stops the booking being saved, as a message, or null.
  String? problem() {
    if (_carName.isEmpty) return tr('pleaseSelectACar');
    final (from, to) = (_pickup, _return);
    if (from == null || to == null) return tr('selectPickupReturnDates');
    // A return before pickup used to be saved as a one-day rental.
    if (to.isBefore(from)) return tr('returnAfterPickup');
    return null;
  }

  /// Saves the booking, then tells the customer about a new chauffeur or
  /// trip status. Call once [problem] is null.
  Future<void> save({
    required String name,
    required String email,
    required String phone,
  }) => runBusy(() async {
    final pickup = Timestamp.fromDate(_pickup!);
    await _update(bookingId, {
      'customerName': name.trim(),
      'userName': name.trim(),
      'user_email': email.trim(),
      'phone': phone.trim(),
      'car_id': ?_carId,
      'car_name': _carName,
      'carName': _carName,
      'brand': _brand,
      'pickupDate': pickup,
      'returnDate': Timestamp.fromDate(_return!),
      'startDate': pickup,
      'days': days,
      'price_per_day': _pricePerDay,
      'total_amount': total,
      'status': _status,
      'tripStatus': _tripStatus,
      // Deleted when unassigned, or the customer would still see a
      // chauffeur (and the Track button).
      'chauffeurId': _chauffeurId ?? FieldValue.delete(),
      'chauffeurName': _chauffeurName,
      'chauffeurPhone': _chauffeurPhone,
      'pickupLocation': ?_pickupPlace?.toMap(),
      'dropoffLocation': ?_dropoffPlace?.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await _notifyCustomer();
  });

  /// Best effort: the booking is saved, so a failed notification must not
  /// show the save as failed (and tempt a second save).
  Future<void> _notifyCustomer() async {
    final userId = booking['userId']?.toString();
    if (userId == null || userId.isEmpty) return;
    final chauffeur = _chauffeurId;
    try {
      if (chauffeur != null &&
          chauffeur.isNotEmpty &&
          chauffeur != (booking['chauffeurId'] ?? '').toString()) {
        await _notifyAssigned(
          userId: userId,
          bookingId: bookingId,
          chauffeurName: _chauffeurName,
        );
      } else if (_tripStatus != _openedTripStatus) {
        await _notifyStatus(
          userId: userId,
          bookingId: bookingId,
          tripStatus: _tripStatus,
        );
      }
    } catch (e) {
      debugPrint('Booking notification failed: $e');
    }
  }

  bool _immobilized = false;
  bool _togglingSecurity = false;
  bool get immobilized => _immobilized;
  bool get isTogglingSecurity => _togglingSecurity;

  /// Locks or unlocks the car's engine.
  Future<void> setImmobilized(bool value) async {
    _togglingSecurity = true;
    notifyListeners();
    try {
      await _setImmobilized(bookingId: bookingId, immobilized: value);
      _immobilized = value;
    } finally {
      _togglingSecurity = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    super.dispose();
  }
}
