import 'dart:async';

import 'package:flutter/material.dart';

import 'motion.dart';

/// A check mark that draws itself stroke by stroke (700 ms, after a
/// 200 ms beat). With [animate] false or reduced motion it is drawn in
/// full at once. Decorative: the screen's title announces the result.
class AnimatedCheckMark extends StatefulWidget {
  final double size;
  final Color color;
  final bool animate;

  const AnimatedCheckMark({
    super.key,
    required this.size,
    required this.color,
    this.animate = true,
  });

  @override
  State<AnimatedCheckMark> createState() => _AnimatedCheckMarkState();
}

class _AnimatedCheckMarkState extends State<AnimatedCheckMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: MotionTokens.signature,
  );
  late final Animation<double> _progress = CurvedAnimation(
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
    if (!widget.animate || reduceMotion(context)) {
      _controller.value = 1;
      return;
    }
    _delay = Timer(const Duration(milliseconds: 200), () {
      if (mounted) unawaited(_controller.forward());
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
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _progress,
        builder: (context, _) => CustomPaint(
          size: Size.square(widget.size),
          painter: CheckMarkPainter(
            progress: _progress.value,
            color: widget.color,
          ),
        ),
      ),
    );
  }
}

/// Paints the first [progress] (0–1) of a check mark's stroke.
class CheckMarkPainter extends CustomPainter {
  final double progress;
  final Color color;

  const CheckMarkPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final w = size.width;
    final path = Path()
      ..moveTo(w * 0.22, w * 0.52)
      ..lineTo(w * 0.42, w * 0.72)
      ..lineTo(w * 0.78, w * 0.32);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * progress), paint);
    }
  }

  @override
  bool shouldRepaint(CheckMarkPainter old) =>
      old.progress != progress || old.color != color;
}
