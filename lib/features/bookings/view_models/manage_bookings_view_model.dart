import '../../../core/mvvm/paged_list_view_model.dart';
import '../../../data/booking_repository.dart';
import '../models/booking.dart';
import '../services/booking_service.dart';

/// The admin's booking list: newest first, a page at a time, live.
class ManageBookingsViewModel extends PagedListViewModel<Booking> {
  ManageBookingsViewModel({
    BookingRepository? repository,
    super.pageSize,
    Future<void> Function(String id)? delete,
  }) : _delete = delete ?? BookingService.deleteBooking,
       super(
         (limit) => (repository ?? BookingRepository.instance)
             .watchNewest(limit: limit)
             .map(
               (snap) => [for (final d in snap.docs) Booking(d.id, d.data())],
             ),
       );

  final Future<void> Function(String id) _delete;

  /// Deletes a booking. The list updates itself from the live query.
  Future<void> deleteBooking(String id) => _delete(id);
}
