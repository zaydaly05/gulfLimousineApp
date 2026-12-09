import '../../../core/mvvm/stream_view_model.dart';
import '../../../core/utils/stream_fallback.dart';
import '../../../data/review_repository.dart';
import '../models/review.dart';

/// Admin moderation: every review, newest first, deletable.
class ReviewsViewModel extends StreamViewModel<List<Review>> {
  ReviewsViewModel({ReviewRepository? repository})
    : this._(repository ?? ReviewRepository.instance);

  ReviewsViewModel._(this._repository)
    : super(
        withFallbackOnError(
          _repository.watchNewestFirst(),
          _repository.watchUnordered,
        ).map((s) => [for (final d in s.docs) Review(d.id, d.data())]),
      );

  final ReviewRepository _repository;

  List<Review> get reviews => value ?? const [];

  Future<void> delete(String id) => _repository.delete(id);
}
