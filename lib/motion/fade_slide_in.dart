import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'motion.dart';

/// Fades [child] in while it rises [MotionTokens.enterOffset] px, once, on
/// first build. [index] staggers siblings by [MotionTokens.staggerStep].
///
/// Only opacity and transform change, so screen readers see the child from
/// the first frame. With reduced motion the child appears in place at once.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration duration;

  const FadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.duration = MotionTokens.long,
  });

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: MotionTokens.enter,
  );
  Timer? _delay;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context) ||
        !ListCascade.shouldAnimate(context, widget.key)) {
      _controller.value = 1;
      return;
    }
    final steps = math.min(widget.index, MotionTokens.staggerMaxItems);
    final delay = MotionTokens.staggerStep * steps;
    if (delay == Duration.zero) {
      unawaited(_controller.forward());
    } else {
      _delay = Timer(delay, () {
        if (mounted) unawaited(_controller.forward());
      });
    }
  }

  @override
  void dispose() {
    _delay?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      // Opacity 0 would otherwise drop the child from screen readers.
      alwaysIncludeSemantics: true,
      child: AnimatedBuilder(
        animation: _curve,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, MotionTokens.enterOffset * (1 - _curve.value)),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}
