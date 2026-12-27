import 'package:flutter/material.dart';

import 'motion.dart';
import 'one_shot.dart';

/// An icon (or any small mark) that grows and fades into place once.
class IconPop extends StatelessWidget {
  const IconPop({super.key, required this.child, this.delay = Duration.zero});

  final Widget child;
  final Duration delay;

  @override
  Widget build(BuildContext context) => OneShot(
    duration: MotionTokens.long,
    delay: delay,
    child: child,
    builder: (context, t, child) {
      final v = MotionTokens.enter.transform(t);
      return Opacity(
        opacity: v,
        alwaysIncludeSemantics: true,
        child: Transform.scale(scale: 0.4 + 0.6 * v, child: child),
      );
    },
  );
}

/// A photo that starts slightly zoomed in and slowly settles, once.
class PhotoSettle extends StatelessWidget {
  const PhotoSettle({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: OneShot(
      duration: MotionTokens.scene,
      child: child,
      builder: (context, t, child) => Transform.scale(
        scale: 1.14 - 0.14 * MotionTokens.enter.transform(t),
        child: child,
      ),
    ),
  );
}

/// A placeholder icon that drifts gently up and down twice, then rests.
class GentleFloat extends StatelessWidget {
  const GentleFloat({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => OneShot(
    duration: const Duration(milliseconds: 4800),
    delay: MotionTokens.long,
    child: child,
    builder: (context, t, child) {
      // Two full down-and-up cycles, starting and ending at rest.
      final phase = (t * 4) % 2;
      final wave = Curves.easeInOutSine.transform(
        phase <= 1 ? phase : 2 - phase,
      );
      return Transform.translate(offset: Offset(0, -8 * wave), child: child);
    },
  );
}

/// How a chart draws itself.
enum ChartRevealStyle {
  /// Bars rise from the axis.
  rise,

  /// A line is drawn from its first month to its last.
  draw,

  /// A ring turns and opens.
  spin,
}

/// Draws a chart in once, when it is first scrolled into view.
class ChartReveal extends StatelessWidget {
  const ChartReveal({super.key, required this.style, required this.child});

  final ChartRevealStyle style;
  final Widget child;

  @override
  Widget build(BuildContext context) => OneShot(
    duration: const Duration(milliseconds: 1100),
    whenVisible: true,
    child: child,
    builder: (context, t, child) {
      if (t == 1) return child!;
      final v = MotionTokens.transition.transform(t);
      return switch (style) {
        ChartRevealStyle.spin => Opacity(
          opacity: v,
          alwaysIncludeSemantics: true,
          child: Transform.rotate(
            angle: -1.6 * (1 - v),
            child: Transform.scale(scale: 0.5 + 0.5 * v, child: child),
          ),
        ),
        _ => ClipRect(
          clipper: _WipeClipper(v, rises: style == ChartRevealStyle.rise),
          child: child,
        ),
      };
    },
  );
}

class _WipeClipper extends CustomClipper<Rect> {
  const _WipeClipper(this.progress, {required this.rises});

  final double progress;
  final bool rises;

  @override
  Rect getClip(Size size) => rises
      ? Rect.fromLTRB(0, size.height * (1 - progress), size.width, size.height)
      // Charts run left to right in both languages.
      : Rect.fromLTRB(0, 0, size.width * progress, size.height);

  @override
  bool shouldReclip(_WipeClipper old) =>
      old.progress != progress || old.rises != rises;
}

/// A number shown through [format] that rolls to its new value when it
/// changes. Screen readers always get the final value.
class RollingAmount extends StatelessWidget {
  const RollingAmount({
    super.key,
    required this.value,
    required this.format,
    this.style,
  });

  final double value;
  final String Function(double value) format;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Semantics(
    label: format(value),
    child: ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: value),
        duration: resolveDuration(context, MotionTokens.signature),
        curve: MotionTokens.enter,
        builder: (context, v, _) =>
            // Whole steps on the way, the exact amount at the end.
            Text(format(v == value ? value : v.roundToDouble()), style: style),
      ),
    ),
  );
}

/// Shakes [child] sideways each time [trigger] changes: a rejected form.
/// The message itself is shown elsewhere; this only draws the eye.
class ShakeOnError extends StatefulWidget {
  const ShakeOnError({super.key, required this.trigger, required this.child});

  /// How many times the form was rejected so far.
  final int trigger;
  final Widget child;

  @override
  State<ShakeOnError> createState() => _ShakeOnErrorState();
}

class _ShakeOnErrorState extends State<ShakeOnError>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: MotionTokens.long,
  );

  static final _offset = TweenSequence<double>([
    for (final (from, to) in [(0, -8), (-8, 7), (7, -4), (-4, 2), (2, 0)])
      TweenSequenceItem(
        tween: Tween<double>(
          begin: from.toDouble(),
          end: to.toDouble(),
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 1,
      ),
  ]);

  @override
  void didUpdateWidget(ShakeOnError old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger && !reduceMotion(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) => Transform.translate(
      offset: Offset(_offset.evaluate(_controller), 0),
      child: child,
    ),
    child: widget.child,
  );
}

/// Lifts [child] a touch under a mouse pointer (web and desktop). Touch
/// screens never trigger it.
class HoverLift extends StatefulWidget {
  const HoverLift({super.key, required this.child});

  final Widget child;

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _over = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => _over = true),
    onExit: (_) => setState(() => _over = false),
    child: AnimatedScale(
      scale: _over && !reduceMotion(context) ? 1.015 : 1,
      duration: MotionTokens.medium,
      curve: MotionTokens.enter,
      child: widget.child,
    ),
  );
}
