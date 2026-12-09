import '../../../core/l10n/content_labels.dart';
import '../../../core/l10n/locale_service.dart';

/// A car the user saved, as it was when saved (name, price, photo).
class FavoriteCar {
  const FavoriteCar(this.id, this.data);

  final String id;
  final Map<String, dynamic> data;

  String get name => carNameOf(data, fallback: tr('carFallback'));
  String get brand => data['brand']?.toString() ?? '';
  double get pricePerDay => (data['price_per_day'] as num?)?.toDouble() ?? 0;
  String? get imageUrl => data['image_url']?.toString();

  /// The car in the shape the car list and rent sheet use.
  Map<String, dynamic> get asCar => {
    'id': id,
    'name': name,
    'brand': brand,
    'pricePerDay': pricePerDay,
    'imageUrl': imageUrl,
    'available': true,
  };
}
