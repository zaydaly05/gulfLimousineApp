import 'package:animations/animations.dart';
import 'package:flutter/material.dart';

import 'motion.dart';

/// Reduced motion: the route still runs its normal length, but the fade
/// finishes in the first half (≤150 ms of a 300 ms route).
const Curve _reducedFade = Interval(0, 0.5, curve: Curves.easeOut);

/// Reduced motion, going back: the fade starts at once and is done in the
/// first half too, instead of holding for 150 ms.
const Curve _reducedFadeBack = Interval(0.5, 1, curve: Curves.easeIn);

/// The app's screen transition: the new page fades in while gliding a short
/// way in from the end side (mirrored for Arabic); the page underneath fades,
/// drifts and sinks back. With reduced motion it is a quick fade only.
class BrandPageTransitionsBuilder extends PageTransitionsBuilder {
  const BrandPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (reduceMotion(context)) {
      return FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: _reducedFade,
          reverseCurve: _reducedFadeBack,
        ),
        child: child,
      );
    }
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final sign = rtl ? -1.0 : 1.0;
    final enter = CurvedAnimation(
      parent: animation,
      curve: MotionTokens.transition,
      reverseCurve: MotionTokens.transition.flipped,
    );
    final under = CurvedAnimation(
      parent: secondaryAnimation,
      curve: MotionTokens.transition,
    );
    // Outer pair: this page drifting back when another covers it.
    // Inner pair: this page arriving.
    return FadeTransition(
      opacity: Tween<double>(begin: 1, end: 0.6).animate(under),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset.zero,
          end: Offset(-0.06 * sign, 0),
        ).animate(under),
        child: ScaleTransition(
          scale: Tween<double>(begin: 1, end: 0.95).animate(under),
          child: FadeTransition(
            opacity: enter,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: Offset(0.16 * sign, 0),
                end: Offset.zero,
              ).animate(enter),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// For swaps that replace the current screen (sign in/out, finishing a
/// payment): the old screen fades out, then the new one fades in.
Route<T> fadeThroughRoute<T>(WidgetBuilder builder) {
  return PageRouteBuilder<T>(
    transitionDuration: MotionTokens.medium,
    reverseTransitionDuration: MotionTokens.medium,
    pageBuilder: (context, _, _) => builder(context),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (reduceMotion(context)) {
        return FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: _reducedFade,
            reverseCurve: _reducedFadeBack,
          ),
          child: child,
        );
      }
      return FadeThroughTransition(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        child: child,
      );
    },
  );
}
