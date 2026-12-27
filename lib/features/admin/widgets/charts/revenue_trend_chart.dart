import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/l10n/locale_service.dart';
import '../../../../core/motion/motion.dart';
import '../../../../core/theme/app_theme.dart';
import 'chart_parts.dart';

class RevenueTrendChart extends StatelessWidget {
  const RevenueTrendChart({super.key, required this.monthly});

  /// One value per month, oldest first; null while loading.
  final Map<DateTime, double>? monthly;

  @override
  Widget build(BuildContext context) {
    final byMonth = this.monthly;
    if (byMonth == null) {
      return ChartCard(
        title: tr('revenueLast6Months'),
        child: Center(child: CircularProgressIndicator(color: AppTheme.accent)),
      );
    }

    final monthly = {
      for (final e in byMonth.entries) monthFormat.format(e.key): e.value,
    };

    return ChartCard(
      title: tr('revenueLast6Months'),
      subtitle: tr(
        'totalEgp',
        args: {
          'toStringAsFixed': monthly.values
              .fold<double>(0, (a, b) => a + b)
              .toStringAsFixed(0),
        },
      ),
      height: 240,
      // Empty: the "no data" message is read instead.
      semanticsSummary: monthly.values.every((v) => v == 0)
          ? null
          : monthlySummary(
              monthly.map((k, v) => MapEntry(k, v.toStringAsFixed(0))),
            ),
      child: monthly.values.every((v) => v == 0)
          ? EmptyChart(message: tr('noPaymentDataYet'))
          : ChartReveal(
              style: ChartRevealStyle.draw,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) =>
                        FlLine(color: Colors.grey.shade200, strokeWidth: 1),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, _) => Text(
                          value >= 1000
                              ? '${(value / 1000).toStringAsFixed(0)}k'
                              : value.toInt().toString(),
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        // One label per month.
                        interval: 1,
                        getTitlesWidget: (value, meta) {
                          final i = value.toInt();
                          if (i < 0 || i >= monthly.keys.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              monthly.keys.elementAt(i),
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  minX: 0,
                  maxX: (monthly.length - 1).toDouble(),
                  lineBarsData: [
                    LineChartBarData(
                      spots: monthly.values
                          .toList()
                          .asMap()
                          .entries
                          .map((e) => FlSpot(e.key.toDouble(), e.value))
                          .toList(),
                      isCurved: true,
                      color: AppTheme.accent,
                      barWidth: 3,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppTheme.accent.withValues(alpha: 0.15),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
