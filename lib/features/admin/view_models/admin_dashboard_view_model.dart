import '../../../core/mvvm/subscriptions.dart';
import '../../../core/mvvm/view_model.dart';
import '../../../data/booking_repository.dart';
import '../../../data/car_repository.dart';
import '../../../data/firestore_repository.dart';
import '../../../data/payment_repository.dart';
import '../../../data/user_repository.dart';
import '../../bookings/utils/booking_fields.dart';
import '../../bookings/utils/booking_stats.dart';

typedef FleetSplit = ({int available, int unavailable});

/// The admin dashboard's stat grid, charts and recent bookings.
///
/// One listener per collection feeds every card and chart that needs it,
/// and each figure is worked out once per change, not on every rebuild.
/// A value is null until its first snapshot arrives (the view shows a
/// spinner); a failed listener gives an empty value instead.
class AdminDashboardViewModel extends ViewModel with Subscriptions {
  AdminDashboardViewModel({
    BookingRepository? bookings,
    CarRepository? cars,
    UserRepository? users,
    PaymentRepository? payments,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    final bookingRepo = bookings ?? BookingRepository.instance;
    watch(
      bookingRepo.watchAll(),
      (s) => _setBookings(s.docs),
      onError: () => _setBookings(const []),
    );
    watch(
      bookingRepo.watchNewest(limit: 5),
      (s) => _recent = s.docs,
      onError: () => _recent = const [],
    );
    watch(
      (cars ?? CarRepository.instance).watchAll(),
      (s) => _setCars(s.docs),
      onError: () => _setCars(const []),
    );
    watch(
      (users ?? UserRepository.instance).watchAll(),
      (s) => _userCount = s.docs.length,
      onError: () => _userCount = 0,
    );
    watch(
      (payments ?? PaymentRepository.instance).watchAll(),
      (s) => _setPayments(s.docs),
      onError: () => _setPayments(const []),
    );
  }

  final DateTime Function() _now;

  int? _bookingCount;
  int? get bookingCount => _bookingCount;

  ExtraKmDashboardStats _extraKm = const ExtraKmDashboardStats(
    pendingCount: 0,
    pendingAmount: 0,
    paidAmount: 0,
  );
  ExtraKmDashboardStats get extraKm => _extraKm;

  List<JsonQueryDocumentSnapshot> _pendingExtraKm = const [];

  /// Bookings whose extra-km charge is still unpaid.
  List<JsonQueryDocumentSnapshot> get pendingExtraKm => _pendingExtraKm;

  List<MapEntry<String, int>>? _statusCounts;

  /// Bookings per status, most common first.
  List<MapEntry<String, int>>? get statusCounts => _statusCounts;

  Map<DateTime, int>? _monthlyBookings;

  /// Bookings in each of the last six months.
  Map<DateTime, int>? get monthlyBookings => _monthlyBookings;

  void _setBookings(List<JsonQueryDocumentSnapshot> docs) {
    final data = docs.map((d) => d.data()).toList();
    _bookingCount = docs.length;
    _extraKm = computeExtraKmStats(docs);
    _pendingExtraKm = docs.where((d) {
      final b = d.data();
      return bookingHasExtraKmCharge(b) &&
          (b['extraKmPaymentStatus'] ?? '') == 'pending';
    }).toList();
    _statusCounts = countByStatus(data, fallback: 'unknown').entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    _monthlyBookings = bookingsPerMonth(data, now: _now(), months: 6);
  }

  List<JsonQueryDocumentSnapshot>? _recent;

  /// The five newest bookings.
  List<JsonQueryDocumentSnapshot>? get recentBookings => _recent;

  int? _carCount;
  int? get carCount => _carCount;

  FleetSplit? _fleet;
  FleetSplit? get fleet => _fleet;

  void _setCars(List<JsonQueryDocumentSnapshot> docs) {
    _carCount = docs.length;
    final available = docs.where((d) => d.data()['available'] == true).length;
    _fleet = (available: available, unavailable: docs.length - available);
  }

  int? _userCount;
  int? get userCount => _userCount;

  double? _revenuePaid;

  /// The sum of paid payments.
  double? get revenuePaid => _revenuePaid;

  Map<DateTime, double>? _monthlyRevenue;

  /// Payment amounts in each of the last six months.
  Map<DateTime, double>? get monthlyRevenue => _monthlyRevenue;

  void _setPayments(List<JsonQueryDocumentSnapshot> docs) {
    final data = docs.map((d) => d.data()).toList();
    _revenuePaid = paidRevenue(data);
    _monthlyRevenue = revenuePerMonth(data, now: _now(), months: 6);
  }
}
