import 'dart:async';

import 'package:flutter/widgets.dart';

import 'motion.dart';

/// Sinks [child] slightly while a finger is on it, then eases back, so
/// cards feel physical. Only the transform changes; layout, hit area and
/// semantics stay the same.
///
/// Give [onTap] for a plain child, or set [scalesChildTaps] when the child
/// handles its own taps (an InkWell, a ListTile): the press is then only
/// watched, never claimed, so ripples and the child's own tap still work.
/// With reduce motion nothing moves; taps behave as usual.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.scalesChildTaps = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool scalesChildTaps;

  /// Scale while held: a small sink, never a bounce.
  static const double pressedScale = 0.97;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: MotionTokens.short,
  );
  late final Animation<double> _scale =
      Tween<double>(begin: 1, end: Pressable.pressedScale).animate(
        CurvedAnimation(
          parent: _press,
          curve: MotionTokens.enter,
          reverseCurve: MotionTokens.exit,
        ),
      );

  bool get _active => widget.onTap != null || widget.scalesChildTaps;

  void _down(PointerDownEvent _) {
    if (!_active || reduceMotion(context)) return;
    unawaited(_press.forward());
  }

  void _up([PointerEvent? _]) {
    if (_press.value == 0 && !_press.isAnimating) return;
    unawaited(_press.reverse());
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget result = AnimatedBuilder(
      animation: _scale,
      builder: (context, child) =>
          Transform.scale(scale: _scale.value, child: child),
      child: widget.child,
    );
    final onTap = widget.onTap;
    if (onTap != null) {
      result = Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: result,
        ),
      );
    }
    return Listener(
      onPointerDown: _down,
      onPointerUp: _up,
      onPointerCancel: _up,
      child: result,
    );
  }
}
