import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/mvvm/view_model_builder.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/utils/safe_insets.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/language_picker.dart';
import '../../../core/widgets/skeleton_list.dart';
import '../view_models/reviews_view_model.dart';

/// Admin: customer reviews, newest first, with delete.
class ManageReviewsScreen extends StatelessWidget {
  const ManageReviewsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(context.t('reviewsTitle')),
        backgroundColor: Colors.black,
        actions: const [
          LanguageToggleButton(dark: true, showText: false),
          SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: liveDataRefresh,
        child: ViewModelBuilder<ReviewsViewModel>(
          create: ReviewsViewModel.new,
          builder: (context, vm) {
            if (vm.isLoading) {
              return const SkeletonList(itemHeight: 110, dark: true);
            }
            if (vm.reviews.isEmpty) {
              return EmptyState(
                icon: Icons.rate_review_outlined,
                message: context.t('noReviews'),
                dark: true,
              );
            }
            return _ReviewList(vm: vm);
          },
        ),
      ),
    );
  }
}

class _ReviewList extends StatelessWidget {
  const _ReviewList({required this.vm});

  final ReviewsViewModel vm;

  @override
  Widget build(BuildContext context) {
    final reviews = vm.reviews;
    return ListCascade(
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16).withSafeBottom(context),
        itemCount: reviews.length,
        itemBuilder: (context, index) {
          final review = reviews[index];
          return FadeSlideIn(
            key: ValueKey(review.id),
            index: index,
            child: Card(
              color: Colors.grey.shade900,
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                title: Text(
                  review.carName ?? context.t('cars'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  '${'★' * review.rating}${'☆' * (5 - review.rating)}\n'
                  '${review.userName ?? context.t('guest')}: ${review.comment}',
                  style: TextStyle(color: Colors.grey.shade400),
                ),
                isThreeLine: true,
                trailing: IconButton(
                  tooltip: context.t('delete'),
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      await vm.delete(review.id);
                    } catch (e) {
                      messenger.showError(e);
                    }
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
