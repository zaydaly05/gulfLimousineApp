import 'package:flutter/material.dart';

/// Calls [onLoadMore] when the user scrolls near the end of [child], so a
/// paged list grows as they read. Safe to fire often: the view model ignores
/// requests while a page is loading or when there is nothing more.
class LoadMoreListener extends StatelessWidget {
  const LoadMoreListener({
    super.key,
    required this.onLoadMore,
    required this.child,
  });

  /// How close to the end (in pixels) the next page starts loading: about
  /// five cards, so it is usually there before the user reaches it.
  static const threshold = 600.0;

  final VoidCallback onLoadMore;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.axis == Axis.vertical &&
              n.metrics.extentAfter < threshold) {
            onLoadMore();
          }
          return false;
        },
        child: child,
      );
}

/// The last row of a paged list: a small spinner while the next page loads.
class LoadMoreFooter extends StatelessWidget {
  const LoadMoreFooter({super.key, required this.isLoadingMore});

  final bool isLoadingMore;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 72,
    child: isLoadingMore
        ? const Center(
            child: SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          )
        : null,
  );
}
