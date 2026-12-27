import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'motion.dart';
import 'one_shot.dart';

/// Soft rings of light that spread out from behind [child] a few times and
/// then stop: "look here". Painted outside the child's bounds, so layout
/// and tap areas don't change.
class PulseHalo extends StatelessWidget {
  const PulseHalo({
    super.key,
    required this.child,
    required this.color,
    required this.radius,
    this.pulses = 3,
    this.spread = 22,
    this.delay = const Duration(milliseconds: 600),
  });

  final Widget child;
  final Color color;

  /// Corner radius of the child, which the rings follow.
  final double radius;
  final int pulses;

  /// How far (logical px) a ring travels.
  final double spread;
  final Duration delay;

  @override
  Widget build(BuildContext context) => OneShot(
    duration: const Duration(milliseconds: 1300) * pulses,
    delay: delay,
    child: child,
    builder: (context, t, child) => CustomPaint(
      painter: _HaloPainter(
        t: t,
        pulses: pulses,
        color: color,
        radius: radius,
        spread: spread,
      ),
      child: child,
    ),
  );
}

class _HaloPainter extends CustomPainter {
  const _HaloPainter({
    required this.t,
    required this.pulses,
    required this.color,
    required this.radius,
    required this.spread,
  });

  final double t;
  final int pulses;
  final Color color;
  final double radius;
  final double spread;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final cycle = (t * pulses) % 1;
    final rect = Offset.zero & size;
    // Two rings, the second half a step behind.
    for (final lag in const [0.0, 0.25]) {
      final p = ((cycle - lag) / 0.75).clamp(0.0, 1.0);
      if (p <= 0 || p >= 1) continue;
      final grow = spread * MotionTokens.enter.transform(p);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          rect.inflate(grow),
          Radius.circular(radius + grow),
        ),
        Paint()..color = color.withValues(alpha: 0.32 * (1 - p)),
      );
    }
  }

  @override
  bool shouldRepaint(_HaloPainter old) => old.t != t || old.color != color;
}

/// Paints [count] pieces flying out from [origin] (a fraction of the size)
/// and falling away, at progress [t]. Nothing is left at 0 or 1.
class BurstPainter extends CustomPainter {
  const BurstPainter({
    required this.t,
    required this.colors,
    this.count = 14,
    this.reach = 34,
    this.gravity = 0,
    this.pieceSize = 5,
    this.origin = Alignment.center,
    this.ribbons = false,
  });

  final double t;
  final List<Color> colors;
  final int count;

  /// How far (logical px) the pieces fly.
  final double reach;

  /// How far (logical px) they fall by the end.
  final double gravity;
  final double pieceSize;
  final Alignment origin;

  /// Turning paper strips instead of dots.
  final bool ribbons;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final start = origin.alongSize(size);
    final out = Curves.easeOutQuart.transform(t);
    final fade = t < 0.6 ? 1.0 : 1 - (t - 0.6) / 0.4;
    // Fixed seed: the same graceful pattern every time.
    final random = math.Random(7);
    for (var i = 0; i < count; i++) {
      final angle = 2 * math.pi * i / count + (random.nextDouble() - 0.5) * 0.5;
      final distance = reach * (0.55 + 0.45 * random.nextDouble()) * out;
      final spin = (random.nextDouble() - 0.5) * 14;
      final scale = 0.6 + 0.6 * random.nextDouble();
      final at =
          start +
          Offset(math.cos(angle), math.sin(angle)) * distance +
          Offset(0, gravity * t * t);
      final paint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: fade);
      if (!ribbons) {
        canvas.drawCircle(at, pieceSize / 2 * scale * (1 - 0.6 * t), paint);
        continue;
      }
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(spin * t);
      final w = pieceSize * scale;
      // Narrowing and widening reads as paper turning in the air.
      final h = w * 2 * math.cos(spin * t * 1.3).abs().clamp(0.15, 1.0);
      canvas
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: w, height: h),
            const Radius.circular(1.5),
          ),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(BurstPainter old) => old.t != t;
}

/// One shower of confetti over the area it fills. Never takes taps.
class Confetti extends StatelessWidget {
  const Confetti({super.key, required this.colors, required this.origin});

  final List<Color> colors;
  final Alignment origin;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: OneShot(
        duration: MotionTokens.scene,
        delay: const Duration(milliseconds: 500),
        builder: (context, t, _) => CustomPaint(
          size: Size.infinite,
          painter: BurstPainter(
            t: t,
            colors: colors,
            count: 70,
            reach: 300,
            gravity: 260,
            pieceSize: 8,
            origin: origin,
            ribbons: true,
          ),
        ),
      ),
    ),
  );
}
