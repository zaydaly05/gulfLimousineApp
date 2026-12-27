import 'package:flutter/material.dart';

import '../../../../core/l10n/locale_service.dart';
import '../../../../core/motion/motion.dart';

/// One tile of the admin dashboard's stat grid: an icon, a value and a label.
/// Give [count] instead of [value] for a plain number, which counts up the
/// first time it appears.
class DashboardCard extends StatelessWidget {
  final String title;
  final String value;
  final int? count;

  /// Money: shown as an amount that rolls to each new value.
  final double? amount;
  final IconData icon;

  const DashboardCard({
    super.key,
    required this.title,
    this.value = '',
    this.count,
    this.amount,
    required this.icon,
  });

  static const _valueStyle = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.bold,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade300,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconPop(child: Icon(icon, color: Colors.orange, size: 32)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (count case final n?)
                CountUpText(value: n, style: _valueStyle)
              else if (amount case final money?)
                RollingAmount(value: money, format: egp, style: _valueStyle)
              else
                Text(value, style: _valueStyle),
              Text(title, style: const TextStyle(color: Colors.grey)),
            ],
          ),
        ],
      ),
    );
  }
}
