import '../../../core/mvvm/stream_view_model.dart';
import '../models/favorite_car.dart';
import '../services/favorites_service.dart';

/// The signed-in user's favourite cars.
class FavoritesViewModel extends StreamViewModel<List<FavoriteCar>> {
  FavoritesViewModel({
    Stream<List<FavoriteCar>>? favorites,
    Future<void> Function(String carId, Map<String, dynamic> car)? toggle,
    Future<Map<String, dynamic>?> Function(String carId)? liveCar,
  }) : _toggle = toggle ?? FavoritesService.toggle,
       _liveCar = liveCar ?? FavoritesService.liveCar,
       super(favorites ?? _watchFavorites());

  static Stream<List<FavoriteCar>> _watchFavorites() =>
      FavoritesService.watchFavorites()?.map(
        (s) => [for (final d in s.docs) FavoriteCar(d.id, d.data())],
      ) ??
      Stream.value(const []);

  final Future<void> Function(String, Map<String, dynamic>) _toggle;
  final Future<Map<String, dynamic>?> Function(String) _liveCar;

  /// Car ids whose live details are loading, so a double tap opens one sheet.
  final _opening = <String>{};

  List<FavoriteCar> get cars => value ?? const [];

  bool isOpening(String carId) => _opening.contains(carId);

  Future<void> toggle(FavoriteCar car) => _toggle(car.id, car.asCar);

  /// The car's current details (price, name, availability) for booking,
  /// not the copy saved with the favourite. Null when it is gone or a load
  /// for it is already running.
  Future<Map<String, dynamic>?> openCar(String carId) async {
    if (!_opening.add(carId)) return null;
    try {
      return await _liveCar(carId);
    } finally {
      _opening.remove(carId);
    }
  }
}
