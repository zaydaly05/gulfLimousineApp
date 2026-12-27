import 'package:flutter/widgets.dart';

import 'motion.dart';

/// A photo window: [child] is a little taller than the window and drifts
/// inside it as the list scrolls, which gives the photo depth. Outside a
/// scrolling list, or with reduced motion, the photo is simply centred.
class Parallax extends StatelessWidget {
  const Parallax({super.key, required this.height, required this.child});

  /// Height of the window. The child is laid out [overscan] times taller.
  final double height;
  final Widget child;

  static const double overscan = 1.22;

  @override
  Widget build(BuildContext context) {
    final scrollable = reduceMotion(context)
        ? null
        : Scrollable.maybeOf(context);
    return ClipRect(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Builder(
          builder: (context) => Flow(
            delegate: _ParallaxDelegate(
              scrollable: scrollable,
              window: context,
            ),
            children: [child],
          ),
        ),
      ),
    );
  }
}

class _ParallaxDelegate extends FlowDelegate {
  _ParallaxDelegate({required this.scrollable, required this.window})
    : super(repaint: scrollable?.position);

  final ScrollableState? scrollable;
  final BuildContext window;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints.tightFor(
        width: constraints.maxWidth,
        height: constraints.maxHeight * Parallax.overscan,
      );

  /// 0 when the window is at the top of the list's view, 1 at the bottom.
  double _place(Size size) {
    final viewport = scrollable?.context.findRenderObject();
    final box = window.findRenderObject();
    if (viewport is! RenderBox ||
        box is! RenderBox ||
        !viewport.hasSize ||
        viewport.size.height <= 0) {
      return 0.5;
    }
    final centre = box.localToGlobal(
      size.center(Offset.zero),
      ancestor: viewport,
    );
    return (centre.dy / viewport.size.height).clamp(0.0, 1.0);
  }

  @override
  void paintChildren(FlowPaintingContext context) {
    final spare = context.getChildSize(0)!.height - context.size.height;
    context.paintChild(
      0,
      transform: Matrix4.translationValues(
        0,
        -spare * (1 - _place(context.size)),
        0,
      ),
    );
  }

  @override
  bool shouldRepaint(_ParallaxDelegate old) =>
      old.scrollable != scrollable || old.window != window;
}
