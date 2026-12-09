import 'package:flutter/material.dart';

import '../../../../core/l10n/locale_service.dart';
import '../../view_models/admin_dashboard_view_model.dart';
import 'booking_status_chart.dart';
import 'fleet_availability_chart.dart';
import 'monthly_bookings_chart.dart';
import 'revenue_trend_chart.dart';

class AdminAnalyticsSection extends StatelessWidget {
  const AdminAnalyticsSection({super.key, required this.vm});

  final AdminDashboardViewModel vm;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('analytics'),
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          RepaintBoundary(child: RevenueTrendChart(monthly: vm.monthlyRevenue)),
          const SizedBox(height: 16),
          // Side-by-side cards share one height. Safe with IntrinsicHeight
          // because each chart sits in a fixed-height box.
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: RepaintBoundary(
                    child: BookingStatusChart(counts: vm.statusCounts),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: RepaintBoundary(
                    child: FleetAvailabilityChart(fleet: vm.fleet),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          RepaintBoundary(
            child: MonthlyBookingsChart(monthly: vm.monthlyBookings),
          ),
        ],
      ),
    );
  }
}
