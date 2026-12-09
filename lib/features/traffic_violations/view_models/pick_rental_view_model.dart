import 'dart:async';

import '../../../core/l10n/locale_service.dart';
import '../../../core/mvvm/view_model.dart';
import '../../../data/booking_repository.dart';
import '../../../data/firestore_repository.dart';
import '../../bookings/utils/booking_fields.dart';
import '../../complimentary/services/complimentary_rental_service.dart';
import '../models/picked_rental.dart';
import '../services/traffic_violation_service.dart';

/// Admin: choose the booking or gift a new ticket belongs to.
class PickRentalViewModel extends ViewModel {
  PickRentalViewModel({
    Stream<JsonQuerySnapshot> Function(String sourceType)? rentalsFor,
  }) : _rentalsFor = rentalsFor ?? _defaultRentals {
    _listen();
  }

  static Stream<JsonQuerySnapshot> _defaultRentals(String sourceType) =>
      sourceType == TrafficViolationService.sourceGift
      ? ComplimentaryRentalService.collection.snapshots()
      : BookingRepository.instance.watchAll();

  /// How many rentals the picker offers, newest first.
  static const limit = 80;

  final Stream<JsonQuerySnapshot> Function(String) _rentalsFor;
  StreamSubscription<JsonQuerySnapshot>? _subscription;

  String _sourceType = TrafficViolationService.sourceBooking;
  String get sourceType => _sourceType;

  /// Switches between paid bookings and gifts; clears the choice.
  set sourceType(String value) {
    if (value == _sourceType) return;
    _sourceType = value;
    _selectedId = null;
    _listen();
    notifyListeners();
  }

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  List<JsonQueryDocumentSnapshot> _rentals = const [];
  List<JsonQueryDocumentSnapshot> get rentals => _rentals;

  String? _selectedId;
  String? get selectedId => _selectedId;

  void select(String id) {
    _selectedId = id;
    notifyListeners();
  }

  /// What the sheet returns; null until a rental is chosen.
  PickedRental? get picked {
    for (final doc in _rentals) {
      if (doc.id == _selectedId) {
        return PickedRental(
          sourceType: _sourceType,
          rentalId: doc.id,
          rentalData: doc.data(),
        );
      }
    }
    return null;
  }

  /// "Customer · car" for the dropdown.
  String labelOf(JsonQueryDocumentSnapshot doc) {
    final data = doc.data();
    final name = _sourceType == TrafficViolationService.sourceGift
        ? (data['recipientName'] ?? tr('guest')).toString()
        : resolveBookingName(data);
    return '$name · ${resolveBookingCar(data)}';
  }

  void _listen() {
    unawaited(_subscription?.cancel());
    _isLoading = true;
    _rentals = const [];
    _subscription = _rentalsFor(_sourceType).listen(
      (s) {
        _rentals = (List.of(
          s.docs,
        )..sort(compareCreatedAtDesc)).take(limit).toList();
        _isLoading = false;
        notifyListeners();
      },
      onError: (Object _) {
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
