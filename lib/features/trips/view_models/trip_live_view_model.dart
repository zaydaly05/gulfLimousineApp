import '../../../core/mvvm/live_value_view_model.dart';
import '../../../data/booking_repository.dart';
import '../../../data/models/geo_location.dart';
import '../services/trip_service.dart';

typedef UpdateLiveLocation = Future<void> Function({
  required String bookingId,
  required double lat,
  required double lng,
});

/// A booking's live trip state: where the car is and how far the trip got.
class TripLiveViewModel extends LiveValueViewModel<Map<String, dynamic>> {
  TripLiveViewModel({
    required this.bookingId,
    required super.initial,
    BookingRepository? repository,
    UpdateLiveLocation? updateLocation,
  }) : _updateLocation = updateLocation ?? TripService.updateLiveLocation,
       super(
         (repository ?? BookingRepository.instance)
             .watchOne(bookingId)
             .map((snap) => snap.data() ?? initial),
       );

  final String bookingId;
  final UpdateLiveLocation _updateLocation;

  LiveLocation get liveLocation {
    final raw = value['liveLocation'];
    return LiveLocation.fromMap(
      raw is Map ? Map<String, dynamic>.from(raw) : null,
    );
  }

  GeoLocation? get pickup => GeoLocation.tryParse(value['pickupLocation']);

  String get tripStatus => (value['tripStatus'] ?? 'assigned').toString();

  /// Sets where the car is now.
  Future<void> moveCarTo(double lat, double lng) =>
      _updateLocation(bookingId: bookingId, lat: lat, lng: lng);

  /// For testing tracking: moves the car a quarter of the way to pickup,
  /// or places it near pickup (or central Cairo) when it has no position.
  Future<void> stepTowardPickup() {
    final live = liveLocation;
    final target = pickup;
    if (live.isValid) {
      final lat = target?.lat ?? GeoLocation.cairoLat;
      final lng = target?.lng ?? GeoLocation.cairoLng;
      return moveCarTo(
        live.lat + (lat - live.lat) * 0.25,
        live.lng + (lng - live.lng) * 0.25,
      );
    }
    if (target != null) {
      return moveCarTo(target.lat - 0.02, target.lng - 0.02);
    }
    return moveCarTo(30.03, 31.22);
  }
}
