import '../../../core/mvvm/view_model.dart';
import '../services/booking_service.dart';

typedef SignAgreement = Future<void> Function({
  required String bookingId,
  required String signatureUrl,
});

/// The rental agreement, accepted with a tick box. Before a booking exists
/// ([bookingId] null) the acceptance is just handed back to checkout.
class RentalAgreementViewModel extends ViewModel {
  RentalAgreementViewModel(this.bookingId, {SignAgreement? sign})
    : _sign = sign ?? BookingService.signRentalAgreement;

  static const acceptedSignature = 'digital_signature_accepted';

  final String? bookingId;
  final SignAgreement _sign;

  bool _accepted = false;
  bool get accepted => _accepted;
  set accepted(bool value) {
    _accepted = value;
    notifyListeners();
  }

  /// What the screen returns: [acceptedSignature] for a new booking, true
  /// once an existing booking is signed, or null when not accepted (or
  /// already signing).
  Future<Object?> sign() async {
    if (!_accepted) return null;
    final id = bookingId;
    if (id == null) return acceptedSignature;
    return runBusy(() async {
      await _sign(bookingId: id, signatureUrl: acceptedSignature);
      return true;
    });
  }
}
