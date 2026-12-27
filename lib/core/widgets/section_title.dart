import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../motion/one_shot.dart';
import '../theme/app_theme.dart';

/// A page section's heading: bold text beside a short accent bar.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // The bar grows to full height when the title is first seen.
        SizedBox(
          width: 4,
          height: 20,
          child: OneShot(
            duration: MotionTokens.signature,
            whenVisible: true,
            builder: (context, t, child) => FractionallySizedBox(
              heightFactor: MotionTokens.enter.transform(t),
              child: child,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppTheme.accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              text,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }
}
