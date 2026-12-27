import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'motion.dart';
import 'one_shot.dart';

/// The app's signature scene: a limousine drives in along a road with its
/// headlights on, slows down and parks. Plays once; decorative. For dark
/// backgrounds. Drives from right to left in Arabic.
class LimousineDrive extends StatelessWidget {
  const LimousineDrive({
    super.key,
    this.height = 46,
    this.delay = const Duration(milliseconds: 300),
  });

  final double height;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: ClipRect(
          child: SizedBox(
            height: height,
            width: double.infinity,
            child: OneShot(
              duration: MotionTokens.scene,
              delay: delay,
              builder: (context, t, _) => CustomPaint(
                painter: LimousinePainter(t: t, mirrored: rtl),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class LimousinePainter extends CustomPainter {
  const LimousinePainter({required this.t, required this.mirrored});

  /// 0: off screen; 1: parked.
  final double t;
  final bool mirrored;

  static const _orange = Color(0xFFFF8C00);

  // The car is drawn in a 120 x 28 box, wheels on its lower edge.
  static const double _carWidth = 120;
  static const double _carHeight = 28;
  static const double _wheel = 5.4;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    if (mirrored) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final road = size.height - 4;
    final scale = (road - 4) / _carHeight * 0.92;
    final carWidth = _carWidth * scale;
    final parked = math.max(0.0, (size.width - carWidth) * 0.42);
    final travel = parked + carWidth + 20;
    final v = Curves.easeOutCubic.transform(t);
    final x = parked - travel * (1 - v);

    _road(canvas, size, road, travel * v);
    canvas
      ..translate(x, road - _carHeight * scale)
      ..scale(scale);
    if (t > 0) {
      _lights(canvas, (size.width - x) / scale);
      _car(canvas, travel * v / scale);
    }
    canvas.restore();
  }

  void _road(Canvas canvas, Size size, double y, double moved) {
    canvas.drawLine(
      Offset(0, y),
      Offset(size.width, y),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..strokeWidth = 1,
    );
    // Lane marks slip backwards as the car moves.
    final dash = Paint()
      ..color = _orange.withValues(alpha: 0.75)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    const gap = 26.0;
    for (var x = -(moved * 0.6 % gap); x < size.width; x += gap) {
      canvas.drawLine(Offset(x, y + 3), Offset(x + 12, y + 3), dash);
    }
  }

  void _lights(Canvas canvas, double room) {
    // The beam opens up as the car slows down.
    final open = 0.55 + 0.45 * Curves.easeOut.transform(t);
    final length = math.min(74.0 * open, math.max(0.0, room - 118));
    if (length > 1) {
      final beam = Rect.fromLTWH(118, 4, length, 24);
      canvas.drawPath(
        Path()
          ..moveTo(118, 15.5)
          ..lineTo(118 + length, 6)
          ..lineTo(118 + length, 28)
          ..lineTo(118, 18.5)
          ..close(),
        Paint()
          ..shader = LinearGradient(
            colors: [
              const Color(0xFFFFE2B0).withValues(alpha: 0.6),
              const Color(0xFFFFE2B0).withValues(alpha: 0),
            ],
          ).createShader(beam),
      );
    }
  }

  void _car(Canvas canvas, double distance) {
    final body = Path()
      ..moveTo(1, 22)
      ..quadraticBezierTo(0, 14, 5, 12.5)
      ..lineTo(17, 11)
      // Rear window up to a long, low roof.
      ..quadraticBezierTo(25, 3.2, 33, 3)
      ..lineTo(76, 3)
      ..quadraticBezierTo(84, 3.4, 93, 11)
      // Bonnet and nose.
      ..quadraticBezierTo(110, 12, 116, 14.5)
      ..quadraticBezierTo(119.5, 17, 119, 22)
      ..close();
    canvas
      ..drawPath(
        body,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Color(0xFFB9B9B9)],
          ).createShader(const Rect.fromLTWH(0, 3, _carWidth, 19)),
      )
      // Windows, with door pillars left between them.
      ..drawPath(
        Path()
          ..moveTo(23, 11)
          ..quadraticBezierTo(28, 5.4, 34, 5.2)
          ..lineTo(41, 5.2)
          ..lineTo(41, 11)
          ..close()
          ..addRect(const Rect.fromLTRB(43, 5.2, 57, 11))
          ..addRect(const Rect.fromLTRB(59, 5.2, 72, 11))
          ..moveTo(74, 5.2)
          ..quadraticBezierTo(80, 5.4, 88, 11)
          ..lineTo(74, 11)
          ..close(),
        Paint()..color = const Color(0xFF1B1B1B),
      )
      // Brand stripe, tail light and headlight.
      ..drawLine(
        const Offset(6, 16),
        const Offset(112, 16),
        Paint()
          ..color = _orange
          ..strokeWidth = 1.2,
      )
      ..drawRRect(
        RRect.fromLTRBR(1, 14, 4, 17.5, const Radius.circular(1)),
        Paint()..color = const Color(0xFFE53935),
      )
      ..drawRRect(
        RRect.fromLTRBR(114, 15, 119, 18.5, const Radius.circular(1.5)),
        Paint()..color = const Color(0xFFFFE2B0),
      );
    for (final wheelX in const [22.0, 98.0]) {
      final hub = Offset(wheelX, _carHeight - _wheel);
      canvas
        ..drawCircle(hub, _wheel, Paint()..color = const Color(0xFF0D0D0D))
        ..drawCircle(hub, 3.4, Paint()..color = const Color(0xFFDADADA));
      final spoke = Paint()
        ..color = const Color(0xFF555555)
        ..strokeWidth = 0.9;
      for (var i = 0; i < 3; i++) {
        final angle = distance / _wheel + i * math.pi / 3;
        final arm = Offset(math.cos(angle), math.sin(angle)) * 3.2;
        canvas.drawLine(hub - arm, hub + arm, spoke);
      }
    }
  }

  @override
  bool shouldRepaint(LimousinePainter old) =>
      old.t != t || old.mirrored != mirrored;
}
