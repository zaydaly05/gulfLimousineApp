import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/l10n/locale_service.dart';
import '../../../../core/motion/motion.dart';
import '../../../../core/theme/app_theme.dart';
import 'chart_parts.dart';

class BookingStatusChart extends StatelessWidget {
  const BookingStatusChart({super.key, required this.counts});

  /// Bookings per status, most common first; null while loading.
  final List<MapEntry<String, int>>? counts;

  static const _colors = [
    AppTheme.accent,
    Color(0xFF4CAF50),
    Color(0xFF2196F3),
    Color(0xFFE91E63),
    Color(0xFF9C27B0),
    Color(0xFF607D8B),
  ];

  @override
  Widget build(BuildContext context) {
    final entries = counts;
    if (entries == null) {
      return ChartCard(
        title: tr('bookingsByStatus'),
        height: 200,
        child: Center(child: CircularProgressIndicator(color: AppTheme.accent)),
      );
    }

    if (entries.isEmpty) {
      return ChartCard(
        title: tr('bookingsByStatus'),
        height: 200,
        child: EmptyChart(message: tr('noBookings')),
      );
    }

    final total = entries.fold<int>(0, (sum, e) => sum + e.value);

    return ChartCard(
      title: tr('bookingsByStatus'),
      height: 200,
      child: Column(
        children: [
          Expanded(
            child: ChartReveal(
              style: ChartRevealStyle.spin,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 32,
                  sections: entries.asMap().entries.map((e) {
                    final pct = total > 0 ? (e.value.value / total * 100) : 0.0;
                    return PieChartSectionData(
                      color: _colors[e.key % _colors.length],
                      value: e.value.value.toDouble(),
                      title: '${pct.toStringAsFixed(0)}%',
                      radius: 42,
                      titleStyle: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
          StatusLegend(
            items: entries
                .asMap()
                .entries
                .map(
                  (e) => (
                    e.value.key,
                    e.value.value,
                    _colors[e.key % _colors.length],
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}
