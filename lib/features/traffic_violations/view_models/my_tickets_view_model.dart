import 'dart:async';

import '../../../core/mvvm/view_model.dart';
import '../../../data/auth_repository.dart';
import '../../../data/firestore_repository.dart';
import '../../bookings/utils/booking_fields.dart';
import '../services/traffic_violation_service.dart';

/// The signed-in customer's traffic tickets. Older tickets were filed by
/// email only, so tickets are found by account and by email, and merged.
class MyTicketsViewModel extends ViewModel {
  MyTicketsViewModel({
    required String? uid,
    Stream<JsonQuerySnapshot>? byId,
    Stream<JsonQuerySnapshot>? byEmail,
  }) : isSignedIn = uid != null {
    if (uid == null) return;
    _isLoading = true;
    _subs.add(
      (byId ?? TrafficViolationService.watchForUserId(uid)).listen((s) {
        _byId = s.docs;
        _isLoading = false;
        notifyListeners();
      }, onError: (Object _) => _stopLoading()),
    );
    if (byEmail != null) {
      _subs.add(
        byEmail.listen((s) {
          _byEmail = s.docs;
          notifyListeners();
        }, onError: (Object _) {}),
      );
    }
  }

  factory MyTicketsViewModel.forCurrentUser() {
    final user = AuthRepository.instance.currentUser;
    final email = user?.email ?? '';
    return MyTicketsViewModel(
      uid: user?.uid,
      byEmail: email.isEmpty
          ? null
          : TrafficViolationService.watchForEmail(email),
    );
  }

  final bool isSignedIn;
  final _subs = <StreamSubscription<JsonQuerySnapshot>>[];
  List<JsonQueryDocumentSnapshot> _byId = const [];
  List<JsonQueryDocumentSnapshot> _byEmail = const [];

  bool _isLoading = false;
  bool get isLoading => _isLoading && tickets.isEmpty;

  void _stopLoading() {
    _isLoading = false;
    notifyListeners();
  }

  /// Newest first; waived tickets are left out.
  List<JsonQueryDocumentSnapshot> get tickets {
    final merged = <String, JsonQueryDocumentSnapshot>{
      for (final d in [..._byId, ..._byEmail]) d.id: d,
    };
    return merged.values
        .where((d) => (d.data()['status'] ?? '') != 'waived')
        .toList()
      ..sort(compareCreatedAtDesc);
  }

  /// Unpaid tickets the customer can pay in the app (cash ones are settled
  /// at the office), and what they come to.
  ({int count, double total}) get dueOnline {
    final due = tickets
        .map((d) => d.data())
        .where(
          (t) =>
              TrafficViolationService.isPending(t) &&
              (t['payment_method'] ?? '') != 'cash',
        );
    return (
      count: due.length,
      total: due.fold(0, (sum, t) => sum + TrafficViolationService.amountOf(t)),
    );
  }

  @override
  void dispose() {
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    super.dispose();
  }
}

typedef PayTicket = Future<void> Function({
  required String violationId,
  required String paymentMethod,
});

/// Paying one traffic ticket.
class TicketPaymentViewModel extends ViewModel {
  TicketPaymentViewModel(this.violationId, {PayTicket? pay})
    : _pay = pay ?? TrafficViolationService.pay;

  final String violationId;
  final PayTicket _pay;

  /// Records the payment; a second call while one runs is ignored.
  Future<void> pay(String method) =>
      runBusy(() => _pay(violationId: violationId, paymentMethod: method));
}
