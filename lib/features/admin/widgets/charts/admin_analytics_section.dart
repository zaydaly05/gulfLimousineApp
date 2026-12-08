import 'package:flutter/material.dart';

import '../../../../core/l10n/locale_service.dart';
import 'revenue_trend_chart.dart';
import 'booking_status_chart.dart';
import 'fleet_availability_chart.dart';
import 'monthly_bookings_chart.dart';

class AdminAnalyticsSection extends StatelessWidget {
  const AdminAnalyticsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('analytics'),
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        RepaintBoundary(child: const RevenueTrendChart()),
        const SizedBox(height: 16),
        // Side-by-side cards share one height. Safe with IntrinsicHeight
        // because each chart sits in a fixed-height box.
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: RepaintBoundary(child: const BookingStatusChart()),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: RepaintBoundary(child: const FleetAvailabilityChart()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        RepaintBoundary(child: const MonthlyBookingsChart()),
      ],
    );
  }
}
