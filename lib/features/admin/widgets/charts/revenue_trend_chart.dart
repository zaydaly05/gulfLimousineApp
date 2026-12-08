import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/l10n/locale_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../data/payment_repository.dart';
import '../../../bookings/utils/booking_fields.dart';
import 'chart_parts.dart';

class RevenueTrendChart extends StatelessWidget {
  const RevenueTrendChart({super.key});

  @override
  Widget build(BuildContext context) {
    return CollectionStream(
      open: PaymentRepository.instance.watchAll,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return ChartCard(
            title: tr('revenueLast6Months'),
            child: Center(
              child: CircularProgressIndicator(color: AppTheme.accent),
            ),
          );
        }

        final monthly = _lastSixMonthsRevenue(snapshot.data?.docs ?? []);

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
              : LineChart(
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
        );
      },
    );
  }

  Map<String, double> _lastSixMonthsRevenue(List<QueryDocumentSnapshot> docs) {
    final now = DateTime.now();
    final months = <String, double>{};
    for (var i = 5; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i, 1);
      months[monthFormat.format(d)] = 0;
    }

    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final date = parseFirestoreDate(data['payment_date']);
      if (date == null) continue;

      final key = monthFormat.format(DateTime(date.year, date.month, 1));
      if (months.containsKey(key)) {
        months[key] = months[key]! + (data['amount'] ?? 0).toDouble();
      }
    }
    return months;
  }
}
