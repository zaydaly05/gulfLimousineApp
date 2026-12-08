import 'dart:async';

import 'package:flutter/material.dart';

import 'motion.dart';

/// One soft pass of light across [child] after [delay], in reading
/// direction. Plays once; afterwards only [child] is built. Under reduce
/// motion it never plays.
class LightSweep extends StatefulWidget {
  final Widget child;
  final Duration delay;

  /// The highlight colour (the brand orange).
  static const glint = Color(0xFFFF8C00);

  const LightSweep({
    super.key,
    required this.child,
    this.delay = const Duration(milliseconds: 900),
  });

  @override
  State<LightSweep> createState() => _LightSweepState();
}

class _LightSweepState extends State<LightSweep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: MotionTokens.signature,
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: MotionTokens.transition,
  );
  Timer? _delay;
  bool _started = false;
  bool _done = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context)) {
      _done = true;
      return;
    }
    _delay = Timer(widget.delay, () {
      if (!mounted) return;
      unawaited(
        _controller.forward().then((_) {
          if (mounted) setState(() => _done = true);
        }),
      );
    });
  }

  @override
  void dispose() {
    _delay?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return AnimatedBuilder(
      animation: _progress,
      child: widget.child,
      builder: (context, child) {
        if (!_controller.isAnimating) return child!;
        // The band (30% wide) travels from fully before to fully after.
        final centre = -0.3 + 1.6 * _progress.value;
        final x = rtl ? 1 - centre : centre;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            // A warm brand-orange glint: a white highlight would vanish
            // on the white title.
            colors: [
              LightSweep.glint.withValues(alpha: 0),
              LightSweep.glint.withValues(alpha: 0.55),
              LightSweep.glint.withValues(alpha: 0),
            ],
            stops: [
              (x - 0.15).clamp(0.0, 1.0),
              x.clamp(0.0, 1.0),
              (x + 0.15).clamp(0.0, 1.0),
            ],
          ).createShader(bounds),
          child: child,
        );
      },
    );
  }
}
