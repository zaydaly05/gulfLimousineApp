import '../../../core/mvvm/live_value_view_model.dart';
import '../../../data/booking_repository.dart';
import '../../../data/models/geo_location.dart';

/// A booking's live trip state: where the car is and how far the trip got.
class TripLiveViewModel extends LiveValueViewModel<Map<String, dynamic>> {
  TripLiveViewModel({
    required String bookingId,
    required super.initial,
    BookingRepository? repository,
  }) : super(
         (repository ?? BookingRepository.instance)
             .watchOne(bookingId)
             .map((snap) => snap.data() ?? initial),
       );

  LiveLocation get liveLocation {
    final raw = value['liveLocation'];
    return LiveLocation.fromMap(
      raw is Map ? Map<String, dynamic>.from(raw) : null,
    );
  }

  String get tripStatus => (value['tripStatus'] ?? 'assigned').toString();
}
