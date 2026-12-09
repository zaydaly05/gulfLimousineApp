import '../../../core/mvvm/stream_view_model.dart';
import '../../../core/utils/stream_fallback.dart';
import '../../../data/auth_repository.dart';
import '../../../data/booking_repository.dart';
import '../../../data/firestore_repository.dart';
import '../models/booking.dart';

/// The customer's own bookings, newest first.
///
/// Bookings are found by uid; if that query fails, by email, which older
/// bookings stored instead of the uid.
class MyBookingsViewModel extends StreamViewModel<List<Booking>> {
  MyBookingsViewModel({
    required String? uid,
    required String? email,
    BookingRepository? repository,
  }) : super(_watch(uid, email, repository ?? BookingRepository.instance));

  /// For the signed-in user.
  factory MyBookingsViewModel.forCurrentUser() {
    final user = AuthRepository.instance.currentUser;
    return MyBookingsViewModel(uid: user?.uid, email: user?.email);
  }

  static Stream<List<Booking>> _watch(
    String? uid,
    String? email,
    BookingRepository repository,
  ) {
    Stream<List<Booking>> byEmail() => email == null
        ? Stream.value(const [])
        : repository.watchForEmail(email).map(_newestFirst);
    if (uid == null) return byEmail();
    return withFallbackOnError(
      repository.watchForUser(uid).map(_newestFirst),
      byEmail,
    );
  }

  static List<Booking> _newestFirst(JsonQuerySnapshot snap) {
    final bookings = [for (final d in snap.docs) Booking(d.id, d.data())];
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    return bookings
      ..sort((a, b) => (b.createdAt ?? epoch).compareTo(a.createdAt ?? epoch));
  }

  List<Booking> get bookings => value ?? const [];
}
