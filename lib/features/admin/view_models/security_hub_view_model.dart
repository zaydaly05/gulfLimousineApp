import '../../../core/mvvm/stream_view_model.dart';
import '../../../data/booking_repository.dart';
import '../../trips/services/trip_service.dart';
import '../models/active_trip.dart';

typedef SetImmobilized = Future<void> Function({
  required String bookingId,
  required bool immobilized,
});

/// Admin: every trip on the road, live, with the engine kill-switch.
class SecurityHubViewModel extends StreamViewModel<List<ActiveTrip>> {
  SecurityHubViewModel({
    BookingRepository? repository,
    SetImmobilized? setImmobilized,
  }) : _setImmobilized = setImmobilized ?? TripService.toggleImmobilization,
       super(
         (repository ?? BookingRepository.instance).watchActiveTrips().map(
           (s) => [for (final d in s.docs) ActiveTrip(d.id, d.data())],
         ),
       );

  final SetImmobilized _setImmobilized;

  List<ActiveTrip> get trips => value ?? const [];

  /// Cuts the engine of a moving trip, or restores it.
  Future<void> toggleEngine(ActiveTrip trip) =>
      _setImmobilized(bookingId: trip.id, immobilized: !trip.isImmobilized);
}
