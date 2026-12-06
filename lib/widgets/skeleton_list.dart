import 'package:flutter/material.dart';

import '../motion/motion.dart';

/// Three placeholder rows shaped like the items that are loading. Stays
/// scrollable so a surrounding pull-to-refresh keeps working, unless
/// [embedded] (inside another scroll view).
class SkeletonList extends StatelessWidget {
  final double itemHeight;
  final bool dark;
  final bool embedded;
  final EdgeInsetsGeometry padding;

  const SkeletonList({
    super.key,
    required this.itemHeight,
    this.dark = false,
    this.embedded = false,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final rows = [
      for (var i = 0; i < 3; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ShimmerBox(height: itemHeight, dark: dark),
        ),
    ];
    if (embedded) {
      return Column(mainAxisSize: MainAxisSize.min, children: rows);
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: padding,
      children: rows,
    );
  }
}
