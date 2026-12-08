import 'package:flutter/material.dart';

import '../../../core/motion/motion.dart';

/// A tappable dashboard count: icon, number and title. While [value] is
/// null (the stream hasn't loaded) it shows a dash; the first real value
/// counts up, later changes jump straight to the new number.
class UserStatCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accent;
  final int? value;
  final VoidCallback? onTap;

  const UserStatCard({
    super.key,
    required this.title,
    required this.icon,
    required this.accent,
    required this.value,
    this.onTap,
  });

  static const _valueStyle = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w900,
    height: 1,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  @override
  Widget build(BuildContext context) {
    return Pressable(
      scalesChildTaps: onTap != null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          elevation: onTap != null ? 2 : 0,
          shadowColor: accent.withValues(alpha: 0.2),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            splashColor: accent.withValues(alpha: 0.1),
            highlightColor: accent.withValues(alpha: 0.05),
            // Announced as "Bookings, 3" rather than "3 Bookings" read off
            // the layout; the visual face below is excluded to avoid repeats.
            child: Semantics(
              button: onTap != null,
              label: title,
              value: value?.toString(),
              child: ExcludeSemantics(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 20,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: onTap != null
                          ? accent.withValues(alpha: 0.4)
                          : Colors.grey.shade200,
                      width: onTap != null ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                          ),
                          Icon(icon, color: accent, size: 24),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (value case final v?)
                        CountUpText(value: v, style: _valueStyle)
                      else
                        const Text('–', style: _valueStyle),
                      const SizedBox(height: 8),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                      if (onTap != null) ...[
                        const SizedBox(height: 8),
                        Icon(
                          Icons.arrow_forward,
                          size: 14,
                          color: accent.withValues(alpha: 0.5),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The count for a stat card from its stream: null while loading, 0 if the
/// stream failed (rather than a dash forever).
int? statCount<T>(AsyncSnapshot<T> snapshot, int Function(T) count) {
  if (snapshot.hasError) return 0;
  final data = snapshot.data;
  return data == null ? null : count(data);
}
