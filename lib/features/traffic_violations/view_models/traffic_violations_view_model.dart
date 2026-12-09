import '../../../core/mvvm/stream_view_model.dart';
import '../../../data/firestore_repository.dart';
import '../../bookings/utils/booking_fields.dart';
import '../services/traffic_violation_filter.dart';
import '../services/traffic_violation_service.dart';

/// Admin: every traffic ticket, newest first, with totals and filters.
class TrafficViolationsViewModel extends StreamViewModel<JsonQuerySnapshot> {
  TrafficViolationsViewModel({Stream<JsonQuerySnapshot>? stream})
    : super(stream ?? TrafficViolationService.watchAll());

  List<JsonQueryDocumentSnapshot> get tickets =>
      List.of(value?.docs ?? const <JsonQueryDocumentSnapshot>[])
        ..sort(compareCreatedAtDesc);

  TrafficViolationFilter _filter = const TrafficViolationFilter();
  TrafficViolationFilter get filter => _filter;
  set filter(TrafficViolationFilter value) {
    _filter = value;
    notifyListeners();
  }

  /// Tickets matching [filter].
  List<JsonQueryDocumentSnapshot> get visible =>
      tickets.where((d) => _filter.matches(d.data())).toList();

  /// Unpaid tickets, newest first.
  List<JsonQueryDocumentSnapshot> get pending => tickets
      .where((d) => TrafficViolationService.isPending(d.data()))
      .toList();

  double get pendingTotal => TrafficViolationService.pendingTotal(tickets);

  double get paidTotal => tickets.fold(0, (total, doc) {
    final data = doc.data();
    if ((data['status'] ?? '') != 'paid') return total;
    return total + TrafficViolationService.amountOf(data);
  });
}
