import '../../../core/l10n/locale_service.dart';
import '../../../data/models/fleet.dart';

/// A car model in the fleet, as the admin manages it.
class Car {
  const Car(this.id, this.data);

  final String id;
  final Map<String, dynamic> data;

  String get name => data['name']?.toString() ?? tr('noName');
  String get brand => data['brand']?.toString() ?? '';
  num? get pricePerDay =>
      data['price_per_day'] is num ? data['price_per_day'] as num : null;

  String? get imageUrl {
    final url = data['image_url']?.toString();
    return url == null || url.isEmpty ? null : url;
  }

  /// The photo's id at Cloudinary, for deleting it with the car.
  String? get publicId => data['public_id']?.toString();

  /// Colours and counts, e.g. "Black × 2, White × 1".
  String get fleetSummary => Fleet.summary(data);
}
