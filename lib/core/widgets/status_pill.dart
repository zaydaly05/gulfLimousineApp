import 'package:flutter/material.dart';

import '../motion/motion.dart';

/// A small rounded badge for booking, ticket and payment statuses.
///
/// The [label] carries the state (never colour alone); [color] is the
/// status hue. The fill is opaque and darkened until white text on it clears
/// WCAG AA (4.5:1), so the pill reads the same on light cards, dark cards
/// and under grayscale or colour-inversion filters.
class StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final double horizontalPadding;
  final double verticalPadding;
  final double radius;
  final double fontSize;

  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.horizontalPadding = 10,
    this.verticalPadding = 4,
    this.radius = 20,
    this.fontSize = 11,
  });

  /// Minimum contrast for body-size text (WCAG 2.2 SC 1.4.3).
  static const double minContrast = 4.5;

  /// Contrast ratio of white text on [background].
  static double contrastWithWhite(Color background) =>
      1.05 / (background.computeLuminance() + 0.05);

  /// [color] darkened (same hue) until white text on it clears [minContrast].
  static Color fillFor(Color color) {
    var hsl = HSLColor.fromColor(color.withValues(alpha: 1));
    while (contrastWithWhite(hsl.toColor()) < minContrast &&
        hsl.lightness > 0) {
      hsl = hsl.withLightness((hsl.lightness - 0.02).clamp(0.0, 1.0));
    }
    return hsl.toColor();
  }

  @override
  Widget build(BuildContext context) {
    // A status change (e.g. Pending → Confirmed) cross-fades rather than
    // snapping; instant under reduce motion.
    return AnimatedSwitcher(
      duration: resolveDuration(context, MotionTokens.medium),
      switchInCurve: MotionTokens.enter,
      switchOutCurve: MotionTokens.exit,
      child: _pill(),
    );
  }

  Widget _pill() {
    return Container(
      key: ValueKey(Object.hash(label, color)),
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: verticalPadding,
      ),
      decoration: BoxDecoration(
        color: fillFor(color),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }
}
