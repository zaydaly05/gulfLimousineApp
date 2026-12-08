import 'package:flutter/widgets.dart';

import 'motion.dart';

/// Cross-fades between states (loading → content, empty → list, one status
/// → another). The switch happens when [childKey] changes. With reduce
/// motion the new state simply replaces the old one.
class MotionSwitcher extends StatelessWidget {
  const MotionSwitcher({
    super.key,
    required this.childKey,
    required this.child,
    this.alignment = Alignment.topCenter,
  });

  final Key childKey;
  final Widget child;

  /// Where the outgoing and incoming states line up while both show.
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final keyed = KeyedSubtree(key: childKey, child: child);
    if (reduceMotion(context)) return keyed;
    return AnimatedSwitcher(
      duration: MotionTokens.medium,
      switchInCurve: MotionTokens.enter,
      switchOutCurve: MotionTokens.exit,
      layoutBuilder: (current, previous) =>
          Stack(alignment: alignment, children: [...previous, ?current]),
      child: keyed,
    );
  }
}
