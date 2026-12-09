import '../../../core/mvvm/view_model.dart';
import '../../reviews/services/review_service.dart';

typedef SubmitReview = Future<void> Function({
  required String bookingId,
  required Map<String, dynamic> booking,
  required int rating,
  required String comment,
});

/// A customer's star rating and comment for a finished booking.
class ReviewBookingViewModel extends ViewModel {
  ReviewBookingViewModel(this.bookingId, this.booking, {SubmitReview? submit})
    : _submit = submit ?? ReviewService.submitReview;

  final String bookingId;
  final Map<String, dynamic> booking;
  final SubmitReview _submit;

  int _rating = 5;
  int get rating => _rating;
  set rating(int stars) {
    _rating = stars;
    notifyListeners();
  }

  /// Sends the review; ignored while one is being sent.
  Future<void> submit(String comment) => runBusy(
    () => _submit(
      bookingId: bookingId,
      booking: booking,
      rating: _rating,
      comment: comment,
    ),
  );
}
