import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/motion/motion.dart';

/// The favourite toggle: a heart that pulses softly (1.0 → 1.15 → 1.0)
/// and gives a light haptic tick when tapped; adding a favourite also
/// sends out a small burst of sparks. Under reduce motion the
/// icon still swaps but nothing scales.
class FavoriteHeartButton extends StatefulWidget {
  final bool isFavorite;
  final VoidCallback onPressed;
  final String tooltip;

  const FavoriteHeartButton({
    super.key,
    required this.isFavorite,
    required this.onPressed,
    required this.tooltip,
  });

  @override
  State<FavoriteHeartButton> createState() => _FavoriteHeartButtonState();
}

class _FavoriteHeartButtonState extends State<FavoriteHeartButton>
    with TickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: MotionTokens.medium,
  );

  // Two eased segments, so the peak is exactly 1.15 with no overshoot.
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.15,
      ).chain(CurveTween(curve: MotionTokens.enter)),
      weight: 1,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.15,
        end: 1.0,
      ).chain(CurveTween(curve: MotionTokens.exit)),
      weight: 1,
    ),
  ]).animate(_controller);

  @override
  void dispose() {
    _controller.dispose();
    _burst.dispose();
    super.dispose();
  }

  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: MotionTokens.signature,
  );

  static const _sparks = [Colors.red, Color(0xFFFF8C00), Color(0xFFFF8A80)];

  void _handlePressed() {
    unawaited(Haptics.selection());
    if (!reduceMotion(context)) {
      unawaited(_controller.forward(from: 0));
      if (!widget.isFavorite) unawaited(_burst.forward(from: 0));
    }
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final switchDuration = resolveDuration(context, MotionTokens.short);
    Widget heart(IconData icon) => AnimatedSwitcher(
      duration: switchDuration,
      child: Icon(icon, key: ValueKey(icon), color: Colors.red),
    );
    return AnimatedBuilder(
      animation: _burst,
      builder: (context, child) => CustomPaint(
        foregroundPainter: BurstPainter(t: _burst.value, colors: _sparks),
        child: child,
      ),
      child: ScaleTransition(
        scale: _scale,
        child: IconButton(
          tooltip: widget.tooltip,
          // Exposes the on/off state to screen readers; the filled vs
          // outlined heart is the visual channel.
          isSelected: widget.isFavorite,
          selectedIcon: heart(Icons.favorite),
          icon: heart(Icons.favorite_border),
          onPressed: _handlePressed,
        ),
      ),
    );
  }
}
