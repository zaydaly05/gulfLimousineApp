import 'dart:async';

import 'package:flutter/widgets.dart';

import 'motion.dart';

/// Shows [value], counting up from 0 the first time it appears. Later
/// changes (live data) show the new number straight away, never a recount.
///
/// Screen readers get the final number from the first frame.
class CountUpText extends StatefulWidget {
  final int value;
  final TextStyle? style;
  final TextAlign? textAlign;

  const CountUpText({
    super.key,
    required this.value,
    this.style,
    this.textAlign,
  });

  static const Duration duration = Duration(milliseconds: 600);

  @override
  State<CountUpText> createState() => _CountUpTextState();
}

class _CountUpTextState extends State<CountUpText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: CountUpText.duration,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context) || widget.value == 0) {
      _controller.value = 1;
    } else {
      unawaited(_controller.forward());
    }
  }

  @override
  void didUpdateWidget(CountUpText oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Live updates jump to the new number; only the first load counts.
    if (oldWidget.value != widget.value) _controller.value = 1;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = (widget.style ?? const TextStyle()).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Semantics(
      value: '${widget.value}',
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = MotionTokens.enter.transform(_controller.value);
            return Text(
              '${(widget.value * t).round()}',
              style: style,
              textAlign: widget.textAlign,
            );
          },
        ),
      ),
    );
  }
}
