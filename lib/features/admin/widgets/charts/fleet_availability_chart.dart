import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/l10n/locale_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../data/car_repository.dart';
import 'chart_parts.dart';

class FleetAvailabilityChart extends StatelessWidget {
  const FleetAvailabilityChart({super.key});

  @override
  Widget build(BuildContext context) {
    return CollectionStream(
      open: CarRepository.instance.watchAll,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return ChartCard(
            title: tr('fleetAvailability'),
            height: 200,
            child: Center(
              child: CircularProgressIndicator(color: AppTheme.accent),
            ),
          );
        }

        var available = 0;
        var unavailable = 0;
        for (final doc in snapshot.data?.docs ?? []) {
          final data = doc.data() as Map<String, dynamic>;
          if (data['available'] == true) {
            available++;
          } else {
            unavailable++;
          }
        }

        if (available + unavailable == 0) {
          return ChartCard(
            title: tr('fleetAvailability'),
            height: 200,
            child: EmptyChart(message: tr('noCarsInFleet')),
          );
        }

        return ChartCard(
          title: tr('fleetAvailability'),
          subtitle: tr(
            'availableUnavailable',
            args: {'available': '$available', 'unavailable': '$unavailable'},
          ),
          height: 200,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 36,
              sections: [
                PieChartSectionData(
                  color: const Color(0xFF4CAF50),
                  value: available.toDouble(),
                  title: '$available',
                  radius: 48,
                  titleStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                PieChartSectionData(
                  color: Colors.grey.shade400,
                  value: unavailable.toDouble(),
                  title: unavailable > 0 ? '$unavailable' : '',
                  radius: 48,
                  titleStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
