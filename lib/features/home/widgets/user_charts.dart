import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/app_theme.dart';
import '../view_models/customer_dashboard_view_model.dart';

/// Month labels for the charts' x axes ("Jan", "Feb", ...).
final _monthFormat = DateFormat('MMM');

class UserAnalyticsSection extends StatelessWidget {
  final CustomerDashboardViewModel vm;

  const UserAnalyticsSection({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => Row(
        children: [
          Expanded(child: UserBookingStatusChart(counts: vm.statusCounts)),
          const SizedBox(width: 12),
          Expanded(
            child: UserMonthlyBookingsChart(monthly: vm.monthlyBookings),
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final Widget child;
  static const double height = 180;

  /// Spoken in place of the drawn chart, e.g. "Jan: 3, Feb: 5".
  final String? semanticsSummary;

  const _ChartCard({
    required this.title,
    required this.child,
    this.semanticsSummary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: height,
            child: semanticsSummary == null
                ? child
                : Semantics(
                    container: true,
                    label: semanticsSummary,
                    child: ExcludeSemantics(child: child),
                  ),
          ),
        ],
      ),
    );
  }
}

class UserBookingStatusChart extends StatelessWidget {
  /// Bookings per status; null while loading.
  final Map<String, int>? counts;

  const UserBookingStatusChart({super.key, required this.counts});

  @override
  Widget build(BuildContext context) {
    final counts = this.counts;
    if (counts == null) {
      return _ChartCard(
        title: tr('bookingStatus'),
        child: Center(
          child: CircularProgressIndicator(
            color: AppTheme.accent,
            strokeWidth: 2,
          ),
        ),
      );
    }

    if (counts.isEmpty) {
      return _ChartCard(
        title: tr('bookingStatus'),
        child: _EmptyChart(message: tr('noBookings')),
      );
    }

    final entries = counts.entries.toList();
    final colors = [
      AppTheme.accent,
      const Color(0xFF4CAF50),
      const Color(0xFF2196F3),
      const Color(0xFFE91E63),
    ];

    return _ChartCard(
      title: context.t('status'),
      child: ChartReveal(
        style: ChartRevealStyle.spin,
        child: PieChart(
          PieChartData(
            sectionsSpace: 2,
            centerSpaceRadius: 20,
            sections: entries.asMap().entries.map((e) {
              return PieChartSectionData(
                color: colors[e.key % colors.length],
                value: e.value.value.toDouble(),
                title: '${e.value.value}',
                radius: 35,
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
    );
  }
}

class UserMonthlyBookingsChart extends StatelessWidget {
  /// Bookings per month, oldest first; null while loading.
  final Map<DateTime, int>? monthly;

  const UserMonthlyBookingsChart({super.key, required this.monthly});

  @override
  Widget build(BuildContext context) {
    final byMonth = this.monthly;
    if (byMonth == null) {
      return _ChartCard(
        title: tr('monthlyActivity'),
        child: Center(
          child: CircularProgressIndicator(
            color: AppTheme.accent,
            strokeWidth: 2,
          ),
        ),
      );
    }

    final monthly = {
      for (final e in byMonth.entries) _monthFormat.format(e.key): e.value,
    };
    final maxY = monthly.values.isEmpty
        ? 1.0
        : monthly.values.reduce((a, b) => a > b ? a : b).toDouble() + 1;

    return _ChartCard(
      title: context.t('trip'),
      semanticsSummary: monthly.values.every((v) => v == 0)
          ? null
          : monthly.entries.map((e) => '${e.key}: ${e.value}').join(', '),
      child: monthly.values.every((v) => v == 0)
          ? _EmptyChart(message: tr('noData'))
          : ChartReveal(
              style: ChartRevealStyle.rise,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: maxY,
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 20,
                        getTitlesWidget: (value, meta) {
                          final i = value.toInt();
                          if (i < 0 || i >= monthly.keys.length) {
                            return const SizedBox.shrink();
                          }
                          return Text(
                            monthly.keys.elementAt(i),
                            style: TextStyle(
                              fontSize: 9,
                              color: Colors.grey.shade600,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: monthly.values.toList().asMap().entries.map((e) {
                    return BarChartGroupData(
                      x: e.key,
                      barRods: [
                        BarChartRodData(
                          toY: e.value.toDouble(),
                          color: AppTheme.primary,
                          width: 12,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
    );
  }
}

class _EmptyChart extends StatelessWidget {
  final String message;

  const _EmptyChart({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        message,
        style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
      ),
    );
  }
}
