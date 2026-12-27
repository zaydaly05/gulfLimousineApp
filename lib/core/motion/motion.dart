/// The app's motion language: one place for timings, curves and the
/// reduce-motion switch. Screens use these, never raw durations or curves.
///
/// Feel: smooth and luxurious. No overshooting, bouncing or springy curves.
library;

import 'package:flutter/widgets.dart';

export 'count_up_text.dart';
export 'effects.dart';
export 'entrance_cascade.dart';
export 'fade_slide_in.dart';
export 'glow.dart';
export 'haptics.dart';
export 'limousine_drive.dart';
export 'list_cascade.dart';
export 'motion_switcher.dart';
export 'parallax.dart';
export 'pressable.dart';
export 'shimmer_box.dart';

abstract final class MotionTokens {
  static const Duration short = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 300);
  static const Duration long = Duration(milliseconds: 450);

  /// Signature moments only (intro reveal, payment success).
  static const Duration signature = Duration(milliseconds: 700);

  /// One-time decorative scenes (the limousine, confetti, a photo
  /// settling). They never delay content or block a tap.
  static const Duration scene = Duration(milliseconds: 2400);

  static const Curve enter = Curves.easeOutCubic;
  static const Curve transition = Curves.easeInOutCubic;
  static const Curve exit = Curves.easeInCubic;

  /// Gap between items of a cascading list.
  static const Duration staggerStep = Duration(milliseconds: 40);

  /// Items past this share the last delay, so long lists don't drag.
  static const int staggerMaxItems = 8;

  /// How far (logical px) an entering element rises.
  static const double enterOffset = 26;

  /// Size an entering element grows from.
  static const double enterScale = 0.95;
}

/// The user's "reduce motion" setting, read at build time.
bool reduceMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context);

/// [normal], or zero when the user asked for reduced motion.
Duration resolveDuration(BuildContext context, Duration normal) =>
    reduceMotion(context) ? Duration.zero : normal;
