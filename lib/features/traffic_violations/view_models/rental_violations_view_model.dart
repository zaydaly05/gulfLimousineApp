import '../../../core/l10n/locale_service.dart';
import '../../../core/mvvm/stream_view_model.dart';
import '../../../core/mvvm/view_model.dart';
import '../../../data/firestore_repository.dart';
import '../../bookings/utils/booking_fields.dart';
import '../services/traffic_violation_service.dart';

/// Admin: the traffic tickets of one booking or gift, shown on its card.
class RentalViolationsViewModel extends StreamViewModel<JsonQuerySnapshot> {
  RentalViolationsViewModel({
    required this.sourceType,
    String? rentalId,
    Stream<JsonQuerySnapshot>? stream,
    Future<void> Function(String id, String status)? setStatus,
  }) : assert(rentalId != null || stream != null),
       _setStatus = setStatus ?? TrafficViolationService.setStatus,
       super(stream ?? TrafficViolationService.watchForRental(rentalId!));

  /// Bookings and gifts can share an id, so tickets are also matched by kind.
  final String sourceType;
  final Future<void> Function(String, String) _setStatus;

  /// Newest first.
  List<JsonQueryDocumentSnapshot> get tickets =>
      (value?.docs ?? const <JsonQueryDocumentSnapshot>[])
          .where((d) => (d.data()['sourceType'] ?? '') == sourceType)
          .toList()
        ..sort(compareCreatedAtDesc);

  double get pendingTotal => TrafficViolationService.pendingTotal(tickets);

  Future<void> markPaid(String id) => _setStatus(id, 'paid');
}

typedef AddTicket = Future<void> Function({
  required String sourceType,
  required String rentalId,
  required Map<String, dynamic> rental,
  required double amount,
  required DateTime violationDate,
  required String status,
  String ticketNumber,
  String violationType,
  String description,
  String location,
});

/// Admin: the "add traffic ticket" form for one rental.
class AddViolationViewModel extends ViewModel {
  AddViolationViewModel({
    required this.sourceType,
    required this.rentalId,
    required this.rental,
    AddTicket? add,
    DateTime Function()? now,
  }) : _add = add ?? TrafficViolationService.add,
       violationDate = (now ?? DateTime.now)();

  final String sourceType;
  final String rentalId;
  final Json rental;
  final AddTicket _add;

  String _violationType = 'speeding';
  String get violationType => _violationType;
  set violationType(String value) {
    _violationType = value;
    notifyListeners();
  }

  /// 'pending', 'paid' or 'waived'.
  String _status = 'pending';
  String get status => _status;
  set status(String value) {
    _status = value;
    notifyListeners();
  }

  DateTime violationDate;

  void setDate(DateTime date) {
    violationDate = date;
    notifyListeners();
  }

  /// A message when [text] is not an amount above zero.
  String? amountProblem(String? text) {
    final n = double.tryParse(text?.trim() ?? '');
    if (n == null || n <= 0) return tr('enterValidAmount');
    return null;
  }

  /// Saves the ticket. False when a save is already running; errors are
  /// rethrown for the view to show. Check [amountProblem] first.
  Future<bool> save({
    required String amount,
    String ticketNumber = '',
    String description = '',
    String location = '',
  }) async {
    final done = await runBusy(() async {
      await _add(
        sourceType: sourceType,
        rentalId: rentalId,
        rental: rental,
        amount: double.parse(amount.trim()),
        violationDate: violationDate,
        status: _status,
        ticketNumber: ticketNumber,
        violationType: _violationType,
        description: description,
        location: location,
      );
      return true;
    });
    return done ?? false;
  }
}
