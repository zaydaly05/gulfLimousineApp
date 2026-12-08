import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/l10n/locale_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../data/booking_repository.dart';
import '../../../bookings/utils/booking_fields.dart';
import 'chart_parts.dart';

class MonthlyBookingsChart extends StatelessWidget {
  const MonthlyBookingsChart({super.key});

  @override
  Widget build(BuildContext context) {
    return CollectionStream(
      open: BookingRepository.instance.watchAll,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return ChartCard(
            title: tr('bookingsPerMonth'),
            child: Center(
              child: CircularProgressIndicator(color: AppTheme.accent),
            ),
          );
        }

        final monthly = _lastSixMonthsBookings(snapshot.data?.docs ?? []);
        final maxY = monthly.values.isEmpty
            ? 1.0
            : monthly.values.reduce((a, b) => a > b ? a : b).toDouble() + 1;

        return ChartCard(
          title: tr('bookingsPerMonth'),
          height: 220,
          semanticsSummary: monthly.values.every((v) => v == 0)
              ? null
              : monthlySummary(monthly.map((k, v) => MapEntry(k, '$v'))),
          child: monthly.values.every((v) => v == 0)
              ? EmptyChart(message: tr('noBookingsInTheLast'))
              : BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: maxY,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (_) =>
                          FlLine(color: Colors.grey.shade200, strokeWidth: 1),
                    ),
                    borderData: FlBorderData(show: false),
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
                          reservedSize: 28,
                          getTitlesWidget: (value, _) => Text(
                            value.toInt().toString(),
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
                            return Text(
                              monthly.keys.elementAt(i),
                              style: TextStyle(
                                fontSize: 10,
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
                            color: e.key.isEven
                                ? AppTheme.accent
                                : AppTheme.primary,
                            width: 18,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
        );
      },
    );
  }

  Map<String, int> _lastSixMonthsBookings(List<QueryDocumentSnapshot> docs) {
    final now = DateTime.now();
    final months = <String, int>{};
    for (var i = 5; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i, 1);
      months[monthFormat.format(d)] = 0;
    }

    for (final doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final date =
          parseFirestoreDate(data['createdAt']) ??
          parseFirestoreDate(data['pickupDate']) ??
          parseFirestoreDate(data['startDate']);
      if (date == null) continue;

      final key = monthFormat.format(DateTime(date.year, date.month, 1));
      if (months.containsKey(key)) {
        months[key] = months[key]! + 1;
      }
    }
    return months;
  }
}
