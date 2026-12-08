import '../../../core/mvvm/paged_list_view_model.dart';
import '../../../data/payment_repository.dart';
import '../../bookings/services/booking_service.dart';
import '../models/payment.dart';

typedef VerifyPayment = Future<void> Function({
  required String paymentId,
  required String bookingId,
  required bool approved,
});

/// Admin: every payment, newest first, paged; confirms manual transfers.
class PaymentsViewModel extends PagedListViewModel<Payment> {
  PaymentsViewModel({
    PaymentRepository? repository,
    super.pageSize,
    VerifyPayment? verify,
  }) : _verify = verify ?? BookingService.verifyManualPayment,
       super(
         (limit) => (repository ?? PaymentRepository.instance)
             .watchNewestFirst(limit: limit)
             .map(
               (snap) => [for (final d in snap.docs) Payment(d.id, d.data())],
             ),
       );

  final VerifyPayment _verify;

  /// Confirms ([approved]) or rejects a manual transfer and its booking.
  Future<void> verify(Payment payment, {required bool approved}) async {
    if (payment.bookingId.isEmpty) {
      throw StateError('Payment ${payment.id} has no booking');
    }
    await _verify(
      paymentId: payment.id,
      bookingId: payment.bookingId,
      approved: approved,
    );
  }
}
