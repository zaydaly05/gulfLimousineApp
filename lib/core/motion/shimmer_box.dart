import 'dart:async';

import 'package:flutter/material.dart';

import 'motion.dart';

/// A rounded placeholder with a slow light sweep, shown where content of a
/// known shape is loading. Decorative: hidden from screen readers. Static
/// with reduced motion.
class ShimmerBox extends StatefulWidget {
  final double? width;
  final double height;
  final double radius;

  /// For dark screens.
  final bool dark;

  const ShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 12,
    this.dark = false,
  });

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      unawaited(_controller.repeat());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.dark ? Colors.grey.shade800 : Colors.grey.shade200;
    final highlight = widget.dark ? Colors.grey.shade700 : Colors.grey.shade100;
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value * 2 - 1; // -1 .. 1 across the box
          return Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              gradient: LinearGradient(
                begin: Alignment(t - 1, 0),
                end: Alignment(t + 1, 0),
                colors: [base, highlight, base],
              ),
            ),
          );
        },
      ),
    );
  }
}
