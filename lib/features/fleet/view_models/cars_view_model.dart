import 'dart:async';

import '../../../core/l10n/content_labels.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/mvvm/stream_view_model.dart';
import '../../../data/car_repository.dart';
import '../../../data/firestore_repository.dart';
import '../services/favorites_service.dart';

/// The customer's car catalog: live fleet, brand chips, search, favourites.
///
/// Cars are maps in the shape [RentableCarCard] and the rent sheet use.
class CarsViewModel extends StreamViewModel<List<Map<String, dynamic>>> {
  CarsViewModel({
    CarRepository? repository,
    Stream<Set<String>>? favoriteIds,
    Future<void> Function(String carId, Map<String, dynamic> car)? toggle,
  }) : _toggle = toggle ?? FavoritesService.toggle,
       super(
         (repository ?? CarRepository.instance).watchAll().map(
           (s) => [for (final d in s.docs) catalogCar(d.id, d.data())],
         ),
       ) {
    _favoritesSub = (favoriteIds ?? FavoritesService.watchFavoriteIds()).listen(
      (ids) {
        _favoriteIds = ids;
        notifyListeners();
      },
    );
  }

  static const allBrands = 'All';

  final Future<void> Function(String, Map<String, dynamic>) _toggle;
  late final StreamSubscription<Set<String>> _favoritesSub;
  Set<String> _favoriteIds = const {};
  String _brand = allBrands;
  String _query = '';

  String get selectedBrand => _brand;

  /// [allBrands] first, then every brand in the fleet, sorted.
  List<String> get brands => [
    allBrands,
    ...{
      for (final car in value ?? const <Map<String, dynamic>>[])
        if ((car['brand'] as String).isNotEmpty) car['brand'] as String,
    }.toList()..sort(),
  ];

  /// Available cars matching the brand chip and the search box.
  List<Map<String, dynamic>> get visibleCars {
    final q = _query.toLowerCase();
    return [
      for (final car in value ?? const <Map<String, dynamic>>[])
        if (car['available'] == true &&
            (_brand == allBrands || car['brand'] == _brand) &&
            (q.isEmpty ||
                car['searchName'].toString().toLowerCase().contains(q) ||
                car['brand'].toString().toLowerCase().contains(q)))
          car,
    ];
  }

  bool isFavorite(String carId) => _favoriteIds.contains(carId);

  void selectBrand(String brand) {
    _brand = brand;
    notifyListeners();
  }

  void search(String query) {
    _query = query;
    notifyListeners();
  }

  Future<void> toggleFavorite(Map<String, dynamic> car) =>
      _toggle(car['id'] as String, car);

  @override
  void dispose() {
    unawaited(_favoritesSub.cancel());
    super.dispose();
  }

  /// A car document in the catalog's shape.
  static Map<String, dynamic> catalogCar(String id, Json data) {
    final price = _price(data['price_per_day']);
    return {
      'id': id,
      'name': carNameOf(data),
      'searchName': '${data['name'] ?? ''} ${data['name_ar'] ?? ''}',
      'brand': (data['brand'] ?? '').toString(),
      'fuel_type': (data['fuel_type'] ?? '').toString(),
      'seats': data['seats'],
      'pricePerDay': price,
      'price': tr('egpPerDay', args: {'amount': price.toStringAsFixed(0)}),
      'imageUrl': data['image_url'],
      'available': data['available'] != false,
      'avgRating': data['avgRating'],
      'reviewCount': data['reviewCount'],
    };
  }

  static double _price(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}
