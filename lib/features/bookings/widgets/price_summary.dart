import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/app_theme.dart';

/// "3 days × 2 cars × EGP 1,500" with the total on the right.
class PriceSummary extends StatelessWidget {
  const PriceSummary({
    super.key,
    required this.days,
    required this.quantity,
    required this.pricePerDay,
  });

  final int days;
  final int quantity;
  final double pricePerDay;

  double get total => pricePerDay * days * quantity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              '$days ${context.t('days')}'
              '${quantity > 1 ? ' × $quantity ${context.t('carsCount')}' : ''}'
              ' × ${egp(pricePerDay)}',
            ),
          ),
          RollingAmount(
            value: total,
            format: egp,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: AppTheme.accent,
            ),
          ),
        ],
      ),
    );
  }
}
