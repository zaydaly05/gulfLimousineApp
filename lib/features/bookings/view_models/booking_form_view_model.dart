import 'dart:async';

import '../../../core/errors/friendly_error.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/mvvm/view_model.dart';
import '../../../data/models/geo_location.dart';
import '../services/booking_service.dart';
import '../utils/rental_dates.dart';

typedef CheckAvailability = Future<FleetAvailability> Function({
  required String carId,
  required DateTime pickup,
  required DateTime returnDate,
});

/// The booking form for one car: dates, places, how many and which
/// colours, with free cars checked on the server for the chosen dates.
class BookingFormViewModel extends ViewModel {
  BookingFormViewModel(this.car, {CheckAvailability? availability})
    : _availability = availability ?? BookingService.availability;

  /// The catalogue car: id, name, brand, pricePerDay, imageUrl.
  final Map<String, dynamic> car;
  final CheckAvailability _availability;

  String get carId => car['id'] as String;
  double get pricePerDay => (car['pricePerDay'] as num?)?.toDouble() ?? 0;

  DateTime? _pickup;
  DateTime? _return;
  DateTime? get pickupDate => _pickup;
  DateTime? get returnDate => _return;

  int get days {
    final (from, to) = (_pickup, _return);
    if (from == null || to == null) return 0;
    return RentalDates.rentalDays(from, to);
  }

  /// A pickup after the return date moves the return to the next day
  /// (or the same day, when the next one is past [last]).
  Future<void> setPickupDate(DateTime date, {required DateTime last}) {
    _pickup = date;
    final back = _return;
    if (back != null && back.isBefore(date)) {
      final next = date.add(const Duration(days: 1));
      _return = next.isAfter(last) ? date : next;
    }
    notifyListeners();
    return refreshAvailability();
  }

  Future<void> setReturnDate(DateTime date) {
    _return = date;
    notifyListeners();
    return refreshAvailability();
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

  FleetAvailability? _avail;
  bool _checking = false;
  String? _availError;
  int _request = 0;

  /// Free cars per colour for the chosen dates; null until checked.
  FleetAvailability? get availability => _avail;
  bool get isChecking => _checking;
  String? get availabilityError => _availError;

  int _quantity = 1;
  int get quantity => _quantity;
  set quantity(int n) {
    _quantity = n;
    notifyListeners();
  }

  List<String> _priority = [];

  /// Colours in the customer's order of preference.
  List<String> get priority => List.unmodifiable(_priority);

  /// Moves a colour up or down. False when it is already at that end.
  bool move(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _priority.length) return false;
    _priority.insert(target, _priority.removeAt(index));
    notifyListeners();
    return true;
  }

  /// Asks the server which cars are free for the chosen dates. Answers to
  /// older date choices are ignored.
  Future<void> refreshAvailability() async {
    final (from, to) = (_pickup, _return);
    if (from == null || to == null) return;
    final request = ++_request;
    _checking = true;
    _availError = null;
    // Forget the previous dates' answer: if this check fails, the old
    // availability must not let the customer continue.
    _avail = null;
    notifyListeners();
    try {
      final avail = await _availability(
        carId: carId,
        pickup: from,
        returnDate: to,
      );
      if (request != _request) return;
      _avail = avail;
      _quantity = _quantity.clamp(
        1,
        avail.totalAvailable < 1 ? 1 : avail.totalAvailable,
      );
      final names = [
        for (final c in avail.colors)
          if (c.name.isNotEmpty) c.name,
      ];
      // Keep the customer's order; new colours go last, most free first.
      final kept = [
        for (final n in _priority)
          if (names.contains(n)) n,
      ];
      final added = [
        for (final n in names)
          if (!kept.contains(n)) n,
      ]..sort((a, b) => avail.freeOf(b).compareTo(avail.freeOf(a)));
      _priority = [...kept, ...added];
    } catch (e) {
      // Server refusals, timeouts and lost connections alike.
      if (request == _request) _availError = friendlyError(e);
    } finally {
      if (request == _request) {
        _checking = false;
        notifyListeners();
      }
    }
  }

  /// What stops the customer continuing, as a message, or null.
  String? problem() {
    final (from, to) = (_pickup, _return);
    if (from == null || to == null) return tr('selectPickupReturnDates');
    if (to.isBefore(from)) return tr('returnAfterPickup');
    if (days < 1) return tr('rentalMinDay');
    if (_pickupPlace == null || _dropoffPlace == null) {
      return tr('selectPickupDropoffLoc');
    }
    if (_availError case final error?) return error;
    final avail = _avail;
    if (avail == null || _checking) return tr('checkingAvailability');
    if (avail.totalAvailable < _quantity) return tr('noCarsFree');
    return null;
  }

  /// The rental to pay for. Call once [problem] is null.
  RentalDetails rental() => RentalDetails(
    carId: carId,
    carName: car['name'] as String,
    brand: car['brand'] as String? ?? '',
    pricePerDay: pricePerDay,
    pickupDate: _pickup!,
    returnDate: _return!,
    days: days,
    pickupLocation: _pickupPlace,
    dropoffLocation: _dropoffPlace,
    quantity: _quantity,
    colorPreferences: _avail!.hasColors ? List.of(_priority) : const [],
  );
}
