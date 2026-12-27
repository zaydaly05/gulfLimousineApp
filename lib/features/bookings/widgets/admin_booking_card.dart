import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/services/whatsapp_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/navigation.dart';
import '../../../core/widgets/status_colors.dart';
import '../../../core/widgets/status_pill.dart';
import '../../admin/views/admin_security_hub.dart';
import '../../traffic_violations/services/traffic_violation_service.dart';
import '../../traffic_violations/widgets/traffic_violations_admin_panel.dart';
import '../models/booking.dart';
import '../utils/booking_fields.dart';
import '../views/edit_booking_screen.dart';
import 'condition_video_chips.dart';
import 'extra_km_admin_panel.dart';

/// One booking in the admin list: details, admin panels and actions.
class AdminBookingCard extends StatelessWidget {
  const AdminBookingCard({
    super.key,
    required this.booking,
    required this.onDelete,
  });

  final Booking booking;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final detail = TextStyle(color: Colors.grey.shade400);
    final strong = TextStyle(color: Colors.grey.shade300);
    final total = b.total;
    final finalTotal = b.finalTotalAfterReturn;

    return Card(
      color: Colors.grey.shade900,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.directions_car, color: Colors.orange),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    b.carName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                StatusPill(
                  label: context.t(b.status.toLowerCase()).toUpperCase(),
                  color: bookingStatusColor(b.status),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text('${context.t('customer')}: ${b.customerName}', style: strong),
            if (b.email.isNotEmpty)
              Text('${context.t('email')}: ${ltr(b.email)}', style: detail),
            if (b.fleetSummary.isNotEmpty)
              Text('${context.t('cars')}: ${b.fleetSummary}', style: strong),
            if (b.pickupText.isNotEmpty)
              Text('${context.t('pickup')}: ${b.pickupText}', style: detail),
            if (b.returnText.isNotEmpty)
              Text(
                '${context.t('returnDate')}: ${b.returnText}',
                style: detail,
              ),
            if (b.pickupAddress.isNotEmpty)
              Text('${context.t('from')}: ${b.pickupAddress}', style: detail),
            if (b.dropoffAddress.isNotEmpty)
              Text('${context.t('to')}: ${b.dropoffAddress}', style: detail),
            if (b.chauffeurName.isNotEmpty)
              Text(
                '${context.t('chauffeur')}: ${b.chauffeurName}',
                style: detail,
              ),
            if (b.tripStatus.isNotEmpty)
              Text(
                '${context.t('trip')}: ${statusLabel(b.tripStatus)}',
                style: detail,
              ),
            if (total != null)
              Text(
                tr(
                  'baseRentalEgp',
                  args: {'toStringAsFixed': total.toStringAsFixed(0)},
                ),
                style: detail,
              ),
            if (finalTotal != null)
              Text(
                '${context.t('finalTotal')}: ${egp(finalTotal)}',
                style: const TextStyle(
                  color: Colors.orange,
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (b.hasExtraKmCharge) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Text('${context.t('extraKm')}: ', style: detail),
                  StatusPill(
                    label: extraKmPaymentStatusLabel(b.data).toUpperCase(),
                    color: extraKmPaymentStatusColor(b.data),
                    horizontalPadding: 8,
                    verticalPadding: 2,
                    radius: 12,
                    fontSize: 10,
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            ExtraKmAdminPanel(bookingId: b.id, booking: b.data, compact: true),
            const SizedBox(height: 8),
            if (b.hasConditionVideos) ...[
              Text(
                tr('conditionVideos'),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              ConditionVideoChips(booking: b.data, carName: b.carName),
              const SizedBox(height: 8),
            ],
            TrafficViolationsAdminPanel(
              sourceType: TrafficViolationService.sourceBooking,
              rentalId: b.id,
              rentalData: b.data,
              compact: true,
            ),
            const SizedBox(height: 8),
            if (b.isTripLive)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: OutlinedButton.icon(
                  onPressed: () => openPage(context, const AdminSecurityHub()),
                  icon: const Icon(
                    Icons.security,
                    color: Colors.orange,
                    size: 18,
                  ),
                  label: Text(
                    tr('liveSecurityTracking'),
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.orange),
                  ),
                ),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (b.phone.isNotEmpty)
                  IconButton(
                    tooltip: tr('whatsappCustomer'),
                    icon: const Icon(
                      Icons.chat_bubble_outline,
                      color: AppTheme.whatsApp,
                    ),
                    onPressed: () => WhatsAppService.messageCustomer(
                      phone: b.phone,
                      customerName: b.customerName,
                      bookingId: b.id,
                    ),
                  ),
                IconButton(
                  tooltip: tr('edit'),
                  icon: const Icon(Icons.edit, color: Colors.blue),
                  onPressed: () => openPage(
                    context,
                    EditBookingScreen(bookingId: b.id, bookingData: b.data),
                  ),
                ),
                IconButton(
                  tooltip: tr('delete'),
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: onDelete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
