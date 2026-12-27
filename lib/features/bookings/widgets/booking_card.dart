import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/status_colors.dart';
import '../../../core/widgets/status_pill.dart';
import '../utils/booking_fields.dart';
import '../utils/booking_progress.dart';
import 'booking_actions.dart';
import 'booking_details.dart';

/// One of the customer's own bookings: what was booked and what to do next.
class BookingCard extends StatelessWidget {
  final String bookingId;
  final Map<String, dynamic> data;

  const BookingCard({super.key, required this.bookingId, required this.data});

  @override
  Widget build(BuildContext context) {
    final progress = BookingProgress(data);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Heading(carName: resolveBookingCar(data), status: progress.status),
            Divider(height: 24, color: Colors.grey.shade200),
            BookingDetails(progress: progress),
            const SizedBox(height: 12),
            BookingActions(bookingId: bookingId, progress: progress),
          ],
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({required this.carName, required this.status});

  final String carName;
  final String status;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: AppTheme.accent.withValues(alpha: 0.15),
          child: const Icon(Icons.directions_car, color: AppTheme.accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            carName,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        StatusPill(
          label: context.t(status.toLowerCase()).toUpperCase(),
          color: bookingStatusColor(status),
        ),
      ],
    );
  }
}
