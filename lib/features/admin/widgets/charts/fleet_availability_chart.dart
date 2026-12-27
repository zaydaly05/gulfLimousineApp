import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/l10n/locale_service.dart';
import '../../../../core/motion/motion.dart';
import '../../../../core/theme/app_theme.dart';
import '../../view_models/admin_dashboard_view_model.dart';
import 'chart_parts.dart';

class FleetAvailabilityChart extends StatelessWidget {
  const FleetAvailabilityChart({super.key, required this.fleet});

  /// Null while loading.
  final FleetSplit? fleet;

  @override
  Widget build(BuildContext context) {
    final fleet = this.fleet;
    if (fleet == null) {
      return ChartCard(
        title: tr('fleetAvailability'),
        height: 200,
        child: Center(child: CircularProgressIndicator(color: AppTheme.accent)),
      );
    }

    final (:available, :unavailable) = fleet;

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
      child: ChartReveal(
        style: ChartRevealStyle.spin,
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
      ),
    );
  }
}
