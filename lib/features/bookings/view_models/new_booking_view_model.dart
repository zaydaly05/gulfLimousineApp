import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/mvvm/stream_view_model.dart';
import '../../../data/car_repository.dart';
import '../../fleet/models/car.dart';
import '../services/booking_service.dart';
import '../utils/rental_dates.dart';

/// Admin: book a car for a customer by hand.
class NewBookingViewModel extends StreamViewModel<List<Car>> {
  NewBookingViewModel({
    CarRepository? repository,
    Future<void> Function(Map<String, dynamic> booking)? create,
  }) : _create = create ?? BookingService.adminCreateBooking,
       super(
         (repository ?? CarRepository.instance).watchAll().map(
           (s) => [for (final d in s.docs) Car(d.id, d.data())],
         ),
       );

  final Future<void> Function(Map<String, dynamic>) _create;

  static const statuses = ['pending', 'confirmed', 'completed', 'cancelled'];

  List<Car> get cars => value ?? const [];

  Car? _car;
  Car? get selectedCar => _car;
  String get _carName => _car?.data['name']?.toString() ?? tr('carFallback');
  double get pricePerDay => _car?.pricePerDay?.toDouble() ?? 0;

  void selectCar(String id) {
    _car = cars.firstWhere((c) => c.id == id);
    notifyListeners();
  }

  String _status = 'pending';
  String get status => _status;
  set status(String value) {
    _status = value;
    notifyListeners();
  }

  DateTime? _pickup;
  DateTime? _return;
  DateTime? get pickupDate => _pickup;
  DateTime? get returnDate => _return;

  /// A pickup after the return date moves the return to the next day.
  set pickupDate(DateTime? date) {
    _pickup = date;
    final back = _return;
    if (date != null && back != null && back.isBefore(date)) {
      _return = date.add(const Duration(days: 1));
    }
    notifyListeners();
  }

  set returnDate(DateTime? date) {
    _return = date;
    notifyListeners();
  }

  int get days {
    final (from, to) = (_pickup, _return);
    if (from == null || to == null) return 0;
    return RentalDates.rentalDays(from, to);
  }

  double get total => pricePerDay * days;

  /// What stops the booking being made, as a message, or null.
  String? problem() {
    if (_car == null) return tr('pleaseSelectACar');
    final (from, to) = (_pickup, _return);
    if (from == null || to == null) return tr('selectPickupReturnDates');
    if (to.isBefore(from)) return tr('returnAfterPickup');
    return null;
  }

  /// Creates the booking. Call once [problem] is null.
  Future<void> create({
    required String name,
    required String email,
    required String phone,
  }) => runBusy(() {
    final pickup = Timestamp.fromDate(_pickup!);
    return _create({
      'customerName': name.trim(),
      'userName': name.trim(),
      'user_email': email.trim(),
      'phone': phone.trim(),
      'car_id': _car!.id,
      'car_name': _carName,
      'carName': _carName,
      'brand': _car!.brand,
      'pickupDate': pickup,
      'returnDate': Timestamp.fromDate(_return!),
      'startDate': pickup,
      'days': days,
      'price_per_day': pricePerDay,
      'total_amount': total,
      'status': _status,
      'payment_method': 'admin',
      'createdAt': FieldValue.serverTimestamp(),
    });
  });
}
