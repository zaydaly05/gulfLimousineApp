import 'dart:async';

import 'package:flutter/material.dart';

import '../motion/motion.dart';

// Totals and filters above the lists on the black admin screens.

/// One choice in a row of filters; orange while [selected].
class DarkFilterChip extends StatelessWidget {
  const DarkFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: Colors.orange,
      backgroundColor: Colors.grey.shade900,
      labelStyle: TextStyle(
        color: selected ? Colors.black : Colors.white,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(color: selected ? Colors.orange : Colors.grey.shade700),
      onSelected: (_) {
        unawaited(Haptics.selection());
        onSelected();
      },
    );
  }
}

/// A labelled amount in a box; [compact] fits three in a row.
class DarkTotalTile extends StatelessWidget {
  const DarkTotalTile(
    this.label,
    this.value, {
    super.key,
    this.compact = false,
  });

  final String label;
  final String value;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 12 : 14),
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade400,
              fontSize: compact ? 11 : 12,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: Colors.orange,
              fontWeight: FontWeight.bold,
              fontSize: compact ? 15 : 18,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
