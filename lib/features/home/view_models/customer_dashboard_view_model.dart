import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/mvvm/subscriptions.dart';
import '../../../core/mvvm/view_model.dart';
import '../../../data/booking_repository.dart';
import '../../../data/car_repository.dart';
import '../../../data/firestore_repository.dart';
import '../../bookings/utils/booking_stats.dart';
import '../../fleet/services/favorites_service.dart';

/// The customer home's live parts: the three stat cards, the recent
/// bookings and the two charts.
///
/// The customer's bookings are read through one listener (by account, or
/// by email for older bookings) that feeds the count, the list and both
/// charts. A value is null until its first snapshot; a failed listener
/// gives an empty value instead of a spinner forever.
class CustomerDashboardViewModel extends ViewModel with Subscriptions {
  CustomerDashboardViewModel({
    required String? userId,
    required String email,
    BookingRepository? bookings,
    CarRepository? cars,
    Stream<Set<String>>? favoriteIds,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       canSeeBookings = userId != null || email.isNotEmpty {
    final bookingRepo = bookings ?? BookingRepository.instance;
    final mine = userId != null
        ? bookingRepo.watchForUser(userId)
        : email.isNotEmpty
        ? bookingRepo.watchForEmail(email)
        : null;
    if (mine == null) {
      _setBookings(const []);
    } else {
      watch(
        mine,
        (s) => _setBookings(s.docs),
        onError: () => _setBookings(const []),
      );
    }
    watch(
      favoriteIds ?? FavoritesService.watchFavoriteIds(),
      (ids) => _favoriteCount = ids.length,
      onError: () => _favoriteCount = 0,
    );
    watch(
      (cars ?? CarRepository.instance).watchAvailable(),
      (s) => _availableCarCount = s.docs.length,
      onError: () => _availableCarCount = 0,
    );
  }

  final DateTime Function() _now;

  /// False when there is neither an account nor an email to look up.
  final bool canSeeBookings;

  int? _bookingCount;
  int? get bookingCount => _bookingCount;

  int? _favoriteCount;
  int? get favoriteCount => _favoriteCount;

  int? _availableCarCount;
  int? get availableCarCount => _availableCarCount;

  List<JsonQueryDocumentSnapshot>? _recent;

  /// The five newest bookings.
  List<JsonQueryDocumentSnapshot>? get recentBookings => _recent;

  Map<String, int>? _statusCounts;
  Map<String, int>? get statusCounts => _statusCounts;

  Map<DateTime, int>? _monthlyBookings;

  /// Bookings in each of the last four months.
  Map<DateTime, int>? get monthlyBookings => _monthlyBookings;

  void _setBookings(List<JsonQueryDocumentSnapshot> docs) {
    final data = docs.map((d) => d.data()).toList();
    _bookingCount = docs.length;
    _recent = _newestFirst(docs).take(5).toList();
    _statusCounts = countByStatus(data, fallback: 'pending');
    _monthlyBookings = bookingsPerMonth(data, now: _now(), months: 4);
  }

  /// Sorted on the client because a server-side orderBy on another field
  /// would need a composite index. Bookings without a date go last.
  static List<JsonQueryDocumentSnapshot> _newestFirst(
    List<JsonQueryDocumentSnapshot> docs,
  ) => [...docs]
    ..sort((a, b) {
      final aDate = a.data()['createdAt'];
      final bDate = b.data()['createdAt'];
      if (aDate is! Timestamp && bDate is! Timestamp) return 0;
      if (aDate is! Timestamp) return 1;
      if (bDate is! Timestamp) return -1;
      return bDate.compareTo(aDate);
    });
}
