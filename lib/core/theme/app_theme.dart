import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../motion/page_transitions.dart';

/// Button labels sink a little while pressed, like the cards do.
Widget _pressedLabel(
  BuildContext context,
  Set<WidgetState> states,
  Widget? child,
) => AnimatedScale(
  scale: states.contains(WidgetState.pressed) && !reduceMotion(context)
      ? 0.93
      : 1,
  duration: MotionTokens.short,
  curve: MotionTokens.enter,
  child: child,
);

class AppTheme {
  static const Color primary = Color(0xFF000000); // Black
  static const Color accent = Color(0xFFFF8C00); // Orange
  static const Color whatsApp = Color(0xFF25D366); // Its brand green
  static const Color background = Color(0xFFF7F7F7); // Soft white

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: background,

    colorScheme: ColorScheme.fromSeed(
      seedColor: accent,
      primary: primary,
      secondary: accent,
      onSecondary: Colors.black,
      // `background` is deprecated and no widget reads it; the page colour
      // comes from scaffoldBackgroundColor above.
    ),

    appBarTheme: const AppBarTheme(
      backgroundColor: primary,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: accent,
        // White on this orange is ~2.4:1 (fails WCAG AA); black is ~8.6:1.
        foregroundColor: Colors.black,
        // Side padding too, so short buttons don't hug their label.
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ).copyWith(foregroundBuilder: _pressedLabel),
    ),

    outlinedButtonTheme: const OutlinedButtonThemeData(
      style: ButtonStyle(foregroundBuilder: _pressedLabel),
    ),

    // Every MaterialPageRoute glides with the brand transition, except on
    // Apple platforms: only the Cupertino transition carries the
    // swipe-from-edge Back gesture people rely on there.
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform:
              platform == TargetPlatform.iOS || platform == TargetPlatform.macOS
              ? const CupertinoPageTransitionsBuilder()
              : const BrandPageTransitionsBuilder(),
      },
    ),

    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: accent,
      foregroundColor: Colors.black,
    ),

    cardTheme: CardThemeData(
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.1),
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),

    dividerTheme: DividerThemeData(thickness: 1, color: Colors.grey.shade200),

    textTheme: const TextTheme(
      headlineSmall: TextStyle(fontWeight: FontWeight.bold),
      bodyMedium: TextStyle(fontSize: 15),
    ),
  );
}
