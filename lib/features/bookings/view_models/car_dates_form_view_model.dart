import '../../../core/l10n/locale_service.dart';
import '../../../core/mvvm/stream_view_model.dart';
import '../../../data/car_repository.dart';
import '../../fleet/models/car.dart';
import '../utils/rental_dates.dart';

/// An admin form that puts one fleet car on given dates: the fleet to
/// choose from, the chosen car, the dates and what they cost. Extended by
/// the manual booking and complimentary rental forms.
class CarDatesFormViewModel extends StreamViewModel<List<Car>> {
  CarDatesFormViewModel({CarRepository? repository})
    : super(
        (repository ?? CarRepository.instance).watchAll().map(
          (s) => [for (final d in s.docs) Car(d.id, d.data())],
        ),
      );

  List<Car> get cars => value ?? const [];

  Car? _car;
  Car? get selectedCar => _car;
  String get carName => _car?.data['name']?.toString() ?? tr('carFallback');
  double get pricePerDay => _car?.pricePerDay?.toDouble() ?? 0;

  void selectCar(String id) {
    _car = cars.firstWhere((c) => c.id == id);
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

  /// Sets both dates for a stay of [days], starting on the chosen pickup
  /// day (or today). The pickup day counts, so one day returns that day.
  void applyDuration(int days) {
    final start = _pickup ?? DateTime.now();
    _pickup = DateTime(start.year, start.month, start.day);
    _return = RentalDates.returnDateFor(_pickup!, days);
    notifyListeners();
  }

  int get days {
    final (from, to) = (_pickup, _return);
    if (from == null || to == null) return 0;
    return RentalDates.rentalDays(from, to);
  }

  double get total => pricePerDay * days;

  /// What is missing or wrong in the car and dates, as a message, or null.
  String? carAndDatesProblem({
    required String missingDates,
    required String returnBeforePickup,
  }) {
    if (_car == null) return tr('pleaseSelectACar');
    final (from, to) = (_pickup, _return);
    if (from == null || to == null) return missingDates;
    if (to.isBefore(from)) return returnBeforePickup;
    return null;
  }
}
