import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/services/maps_launcher.dart';
import '../../../core/services/whatsapp_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/navigation.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../payments/views/paymob_checkout_screen.dart';
import '../../trips/views/car_condition_capture_screen.dart';
import '../../trips/views/odometer_capture_screen.dart';
import '../../trips/views/track_trip_screen.dart';
import '../services/booking_service.dart';
import '../utils/booking_fields.dart';
import '../utils/booking_progress.dart';
import '../views/rental_agreement_screen.dart';
import '../views/review_booking_screen.dart';
import 'action_button_row.dart';

/// The buttons for what a customer can do with a booking right now, in the
/// order a rental happens.
class BookingActions extends StatelessWidget {
  const BookingActions({
    super.key,
    required this.bookingId,
    required this.progress,
  });

  final String bookingId;
  final BookingProgress progress;

  Map<String, dynamic> get _data => progress.data;

  @override
  Widget build(BuildContext context) {
    return ActionButtonRow(
      children: [
        ..._payAndTravel(context),
        if (progress.canContactChauffeur) ..._contactChauffeur(context),
        ..._pickUp(context),
        ..._bringBack(context),
        if (progress.canCancel)
          OutlinedButton.icon(
            onPressed: () => _cancel(context),
            icon: const Icon(
              Icons.cancel_outlined,
              size: 18,
              color: Colors.red,
            ),
            label: Text(
              context.t('cancel'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        if (progress.canReview)
          OutlinedButton.icon(
            onPressed: () => openPage(
              context,
              ReviewBookingScreen(bookingId: bookingId, bookingData: _data),
            ),
            icon: const Icon(Icons.star_outline, size: 18),
            label: Text(context.t('rateCar')),
          ),
      ],
    );
  }

  List<Widget> _payAndTravel(BuildContext context) => [
    if (progress.canPayOnline)
      ElevatedButton.icon(
        onPressed: () => openPage(
          context,
          PaymobCheckoutScreen(
            bookingId: bookingId,
            amount: (_data['total_amount'] as num?)?.toDouble() ?? 0,
          ),
        ),
        icon: const Icon(Icons.payment, size: 18),
        label: Text(context.t('payNow')),
      ),
    if (progress.pickupLocation case final place?)
      OutlinedButton.icon(
        onPressed: () => MapsLauncher.openDirections(destination: place),
        icon: const Icon(Icons.directions, size: 18),
        label: Text(context.t('directions')),
      ),
    if (progress.canTrack)
      ElevatedButton.icon(
        onPressed: () => openPage(
          context,
          TrackTripScreen(bookingId: bookingId, bookingData: _data),
        ),
        icon: const Icon(Icons.map, size: 18),
        label: Text(context.t('trackTrip')),
      ),
  ];

  List<Widget> _contactChauffeur(BuildContext context) => [
    OutlinedButton.icon(
      onPressed: () => WhatsAppService.messageChauffeur(
        phone: progress.chauffeurPhone,
        carName: resolveBookingCar(_data),
        bookingId: bookingId,
      ),
      icon: const Icon(
        Icons.chat_bubble_outline,
        size: 18,
        color: AppTheme.whatsApp,
      ),
      label: Text(context.t('whatsapp')),
    ),
    OutlinedButton.icon(
      onPressed: () => MapsLauncher.callPhone(progress.chauffeurPhone),
      icon: const Icon(Icons.call, size: 18),
      label: Text(context.t('call')),
    ),
  ];

  List<Widget> _pickUp(BuildContext context) => [
    if (progress.canSignAgreement)
      ElevatedButton.icon(
        onPressed: () => _openThenTell(
          context,
          RentalAgreementScreen(bookingId: bookingId, bookingData: _data),
          'agreementSigned',
        ),
        icon: const Icon(Icons.assignment_turned_in, size: 18),
        label: Text(context.t('signAgreement')),
        style: _filled(Colors.blue),
      ),
    if (progress.canRecordPickupKm)
      ElevatedButton.icon(
        onPressed: () => _openThenTell(
          context,
          OdometerCaptureScreen(
            bookingId: bookingId,
            bookingData: _data,
            mode: OdometerCaptureMode.start,
          ),
          'pickupKmRecorded',
        ),
        icon: const Icon(Icons.camera_alt, size: 18),
        label: Text(context.t('recordPickupKm')),
      ),
    if (progress.canRecordPickupVideo)
      _videoButton(
        context,
        ConditionCaptureMode.pickup,
        'conditionVideoPickup',
      ),
  ];

  List<Widget> _bringBack(BuildContext context) => [
    if (progress.canRecordReturnKm)
      ElevatedButton.icon(
        onPressed: () => _openThenTell(
          context,
          OdometerCaptureScreen(
            bookingId: bookingId,
            bookingData: _data,
            mode: OdometerCaptureMode.end,
          ),
          'returnKmRecorded',
        ),
        icon: const Icon(Icons.camera_enhance, size: 18),
        label: Text(context.t('recordReturnKm')),
        style: _filled(Colors.orange, text: Colors.black),
      ),
    if (progress.canRecordReturnVideo)
      _videoButton(
        context,
        ConditionCaptureMode.returnMode,
        'conditionVideoReturn',
      ),
  ];

  Widget _videoButton(
    BuildContext context,
    ConditionCaptureMode mode,
    String labelKey,
  ) => ElevatedButton.icon(
    onPressed: () => openPage(
      context,
      CarConditionCaptureScreen(bookingId: bookingId, mode: mode),
    ),
    icon: const Icon(Icons.videocam, size: 18),
    label: Text(context.t(labelKey)),
    style: _filled(Colors.blueGrey),
  );

  static ButtonStyle _filled(Color color, {Color text = Colors.white}) =>
      ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: text);

  /// Opens [screen] and, when it reports success, says so.
  static Future<void> _openThenTell(
    BuildContext context,
    Widget screen,
    String messageKey,
  ) async {
    final done = await openPage<bool>(context, screen);
    if (done != true || !context.mounted) return;
    ScaffoldMessenger.of(context).showInfo(context.t(messageKey));
  }

  Future<void> _cancel(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: context.t('cancelBookingQ'),
      message: context.t('cannotBeUndone'),
      confirmLabel: context.t('cancelBookingBtn'),
      cancelLabel: context.t('keep'),
      confirmColor: Colors.red,
    );
    if (!confirmed || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final cancelled = context.t('bookingCancelled');
    try {
      await BookingService.cancelBooking(bookingId);
      messenger.showInfo(cancelled);
    } catch (e) {
      messenger.showError(e);
    }
  }
}
