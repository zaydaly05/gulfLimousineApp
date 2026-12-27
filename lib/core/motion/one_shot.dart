import 'dart:async';

import 'package:flutter/widgets.dart';

import 'motion.dart';

/// Plays an animation from 0 to 1 once, after [delay], and hands the raw
/// progress to [builder]. The shared engine of the one-time effects: it
/// never loops, and with reduced motion it starts at 1 (the end state).
///
/// With [whenVisible], it waits until the widget is scrolled into view, so
/// effects further down a page are not over before anyone sees them.
class OneShot extends StatefulWidget {
  const OneShot({
    super.key,
    required this.duration,
    required this.builder,
    this.delay = Duration.zero,
    this.whenVisible = false,
    this.child,
  });

  final Duration duration;
  final Duration delay;
  final bool whenVisible;
  final Widget Function(BuildContext context, double t, Widget? child) builder;

  /// Passed to [builder] unchanged, so it isn't rebuilt every frame.
  final Widget? child;

  @override
  State<OneShot> createState() => _OneShotState();
}

class _OneShotState extends State<OneShot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  Timer? _delay;
  ScrollPosition? _position;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _started = true;
      _delay?.cancel();
      _stopWatching();
      _controller.value = 1;
      return;
    }
    if (_started) return;
    final position = widget.whenVisible
        ? Scrollable.maybeOf(context)?.position
        : null;
    if (position == null) {
      _start();
      return;
    }
    if (position == _position) return;
    _stopWatching();
    _position = position..addListener(_startIfVisible);
    WidgetsBinding.instance.addPostFrameCallback((_) => _startIfVisible());
  }

  void _startIfVisible() {
    if (!mounted || _started) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    // A little inside the screen, so the start of the effect is seen.
    final line = MediaQuery.sizeOf(context).height * 0.92;
    final position = _position;
    final atEnd =
        position != null &&
        position.hasContentDimensions &&
        position.extentAfter < 1;
    if (atEnd || box.localToGlobal(Offset.zero).dy < line) _start();
  }

  void _start() {
    _started = true;
    _stopWatching();
    if (widget.delay == Duration.zero) {
      unawaited(_controller.forward());
    } else {
      _delay = Timer(widget.delay, () {
        if (mounted) unawaited(_controller.forward());
      });
    }
  }

  void _stopWatching() {
    _position?.removeListener(_startIfVisible);
    _position = null;
  }

  @override
  void dispose() {
    _delay?.cancel();
    _stopWatching();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) =>
        widget.builder(context, _controller.value, child),
    child: widget.child,
  );
}
