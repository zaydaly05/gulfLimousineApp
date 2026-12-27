import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'motion.dart';

/// Where a [FadeSlideIn] comes from. Start and end follow the reading
/// direction, so they are mirrored in Arabic.
enum EnterFrom { below, start, end }

/// Fades [child] in while it glides [MotionTokens.enterOffset] px and grows
/// to full size, once, on first build. [index] staggers siblings by [MotionTokens.staggerStep].
///
/// Only opacity and transform change, so screen readers see the child from
/// the first frame. With reduced motion the child appears in place at once.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration duration;
  final EnterFrom from;

  const FadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.duration = MotionTokens.long,
    this.from = EnterFrom.below,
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
    final entrance = ListCascade.entranceOf(context, widget.key);
    if (reduceMotion(context) || entrance == ListEntrance.none) {
      _controller.value = 1;
      return;
    }
    if (entrance == ListEntrance.scrolledIn) {
      // Quick and undelayed, so scrolling never waits for content.
      _controller.duration = MotionTokens.medium;
      unawaited(_controller.forward());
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
    final ltr = Directionality.of(context) == TextDirection.ltr;
    final direction = switch (widget.from) {
      EnterFrom.below => const Offset(0, 1),
      EnterFrom.start => Offset(ltr ? -1 : 1, 0),
      EnterFrom.end => Offset(ltr ? 1 : -1, 0),
    };
    return FadeTransition(
      opacity: _curve,
      // Opacity 0 would otherwise drop the child from screen readers.
      alwaysIncludeSemantics: true,
      child: AnimatedBuilder(
        animation: _curve,
        builder: (context, child) => Transform.translate(
          offset: direction * (MotionTokens.enterOffset * (1 - _curve.value)),
          child: Transform.scale(
            scale:
                MotionTokens.enterScale +
                (1 - MotionTokens.enterScale) * _curve.value,
            child: child,
          ),
        ),
        child: widget.child,
      ),
    );
  }
}
