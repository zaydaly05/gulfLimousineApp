import 'package:latlong2/latlong.dart';

import '../../../core/l10n/locale_service.dart';

/// A booking whose trip is on the road, as the security hub shows it.
class ActiveTrip {
  const ActiveTrip(this.id, this.data);

  final String id;
  final Map<String, dynamic> data;

  /// The car's last reported position. Firestore may hold the coordinates
  /// as int or double.
  LatLng? get position {
    final location = data['liveLocation'];
    if (location is! Map) return null;
    final lat = location['lat'], lng = location['lng'];
    if (lat is! num || lng is! num) return null;
    return LatLng(lat.toDouble(), lng.toDouble());
  }

  String get carName =>
      (data['carName'] ?? data['car_name'] ?? tr('carFallback')).toString();
  String get customerName =>
      (data['customerName'] ?? data['userName'] ?? tr('customer')).toString();
  String get phone => (data['phone'] ?? '').toString();

  bool get isImmobilized {
    final security = data['security'];
    return security is Map && security['isImmobilized'] == true;
  }
}
