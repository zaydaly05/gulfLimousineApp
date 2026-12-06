import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../widgets/skeleton_list.dart';
import '../models/geo_location.dart';
import '../services/booking_service.dart';
import '../services/km_billing_service.dart';
import '../services/maps_launcher.dart';
import '../widgets/admin_charts.dart';
import '../services/whatsapp_service.dart';
import 'car_condition_capture_screen.dart';
import 'odometer_capture_screen.dart';
import 'rental_agreement_screen.dart';
import 'review_booking_screen.dart';
import 'track_trip_screen.dart';
import '../l10n/locale_service.dart';
import '../utils/live_refresh.dart';
import '../widgets/condition_video_chips.dart';
import '../theme/app_theme.dart';
import '../widgets/status_pill.dart';
import '../widgets/action_button_row.dart';
import 'paymob_checkout_screen.dart';
import '../models/fleet.dart';
import '../utils/safe_insets.dart';
import '../widgets/app_feedback.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  // Streams are created once (late = on first use), not in build():
  // a rebuild (e.g. language change) would otherwise reopen the
  // Firestore listener and flash the loading spinner.
  final _bookingsStream = BookingService.userBookingsStream();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.t('myBookings'))),
      body: RefreshIndicator(
        onRefresh: liveDataRefresh,
        child: StreamBuilder<QuerySnapshot>(
          stream: _bookingsStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SkeletonList(itemHeight: 96);
            }

            if (snapshot.hasError) {
              return const _BookingsFallbackByEmail();
            }

            final docs = sortedByCreatedAtDesc(
              snapshot.data?.docs ?? const <QueryDocumentSnapshot>[],
            );
            if (docs.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 400, child: _EmptyBookings()),
                ],
              );
            }

            return ListCascade(
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  24 + MediaQuery.viewPaddingOf(context).bottom,
                ),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data() as Map<String, dynamic>;
                  // Keyed by booking id: live updates don't replay it.
                  return FadeSlideIn(
                    key: ValueKey(doc.id),
                    index: index,
                    child: _BookingCard(bookingId: doc.id, data: data),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _EmptyBookings extends StatelessWidget {
  const _EmptyBookings();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              context.t('noBookingsYet'),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              context.t('noBookingsSub'),
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookingsFallbackByEmail extends StatefulWidget {
  const _BookingsFallbackByEmail();

  @override
  State<_BookingsFallbackByEmail> createState() =>
      _BookingsFallbackByEmailState();
}

class _BookingsFallbackByEmailState extends State<_BookingsFallbackByEmail> {
  // Streams are created once (late = on first use), not in build():
  // a rebuild (e.g. language change) would otherwise reopen the
  // Firestore listener and flash the loading spinner.
  final _bookingsStream = BookingService.userBookingsStreamByEmail();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: _bookingsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SkeletonList(itemHeight: 96);
        }
        final docs = sortedByCreatedAtDesc(
          snapshot.data?.docs ?? const <QueryDocumentSnapshot>[],
        );
        if (docs.isEmpty) {
          return const _EmptyBookings();
        }
        return ListCascade(
          child: ListView.builder(
            padding: EdgeInsets.all(16).withSafeBottom(context),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              return FadeSlideIn(
                key: ValueKey(doc.id),
                index: index,
                child: _BookingCard(bookingId: doc.id, data: data),
              );
            },
          ),
        );
      },
    );
  }
}

class _BookingCard extends StatelessWidget {
  final String bookingId;
  final Map<String, dynamic> data;

  const _BookingCard({required this.bookingId, required this.data});

  Future<void> _cancel(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.t('cancelBookingQ')),
        content: Text(context.t('cannotBeUndone')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.t('keep')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              context.t('cancelBookingBtn'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await BookingService.cancelBooking(bookingId);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showInfo(context.t('bookingCancelled'));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = (data['status'] ?? 'pending').toString();
    final statusTranslated = context.t(status.toLowerCase());
    final tripStatus = (data['tripStatus'] ?? '').toString();
    final carName = resolveBookingCar(data);
    final pickup = formatBookingDate(data['pickupDate'] ?? data['startDate']);
    final returnD = formatBookingDate(data['returnDate']);
    final total = data['total_amount'];
    final days = data['days'];
    final pickupLoc = GeoLocation.tryParse(data['pickupLocation']);
    final dropoffLoc = GeoLocation.tryParse(data['dropoffLocation']);
    final hasChauffeur = (data['chauffeurId'] ?? '').toString().isNotEmpty;
    // Same rule as BookingService.cancelBooking, so the button isn't offered
    // only to fail once the pickup time has passed.
    final pickupAt = parseFirestoreDate(
      data['pickupDate'] ?? data['startDate'],
    );
    final canCancel =
        (status == 'pending' || status == 'confirmed') &&
        (pickupAt == null || !pickupAt.isBefore(DateTime.now()));
    final canTrack =
        hasChauffeur &&
        status != 'cancelled' &&
        tripStatus != 'completed' &&
        tripStatus != 'cancelled';
    final canReview = status == 'completed' && data['reviewed'] != true;

    final odometer = data['odometer'];
    final kmAllowance = data['kmAllowance'];
    final startKm = odometer is Map ? odometer['startKm'] : null;
    final endKm = odometer is Map ? odometer['endKm'] : null;
    final hasStartKm = startKm != null;
    final hasEndKm = endKm != null;
    final canRecordStart =
        !hasStartKm &&
        status != 'cancelled' &&
        status != 'completed' &&
        (status == 'confirmed' || status == 'pending');

    final agreement = data['agreement'];
    final isSigned = agreement is Map && agreement['isSigned'] == true;

    final canRecordEnd = hasStartKm && !hasEndKm && status != 'cancelled';

    final hasPickupVideo = data['pickupVideo'] != null;
    final hasReturnVideo = data['returnVideo'] != null;
    final canRecordPickupVideo =
        !hasPickupVideo && (status == 'confirmed' || status == 'pending');
    // 'in_progress' lives on tripStatus (set when pickup km is recorded);
    // booking status never takes that value, so checking status hid the
    // return-video button forever.
    final canRecordReturnVideo =
        hasStartKm &&
        !hasReturnVideo &&
        status != 'cancelled' &&
        tripStatus == 'in_progress';

    final finalAmount = data['final_amount'];
    final extraKmCharge = kmAllowance is Map
        ? (kmAllowance['extraKmChargeEgp'] as num?)?.toDouble()
        : null;
    final drivenKm = kmAllowance is Map
        ? (kmAllowance['drivenKm'] as num?)?.toInt()
        : null;
    final allowedKm = kmAllowance is Map
        ? (kmAllowance['allowedKm'] as num?)?.toInt()
        : null;
    final extraKm = kmAllowance is Map
        ? (kmAllowance['extraKm'] as num?)?.toInt()
        : null;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.directions_car, color: AppTheme.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    carName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                StatusPill(
                  label: statusTranslated.toUpperCase(),
                  color: bookingStatusColor(status),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (pickup.isNotEmpty)
              _row(Icons.event, context.t('pickup'), pickup),
            if (returnD.isNotEmpty)
              _row(Icons.event_available, context.t('returnDate'), returnD),
            if (days != null)
              _row(
                Icons.timelapse,
                context.t('duration'),
                '$days ${context.t('days')}',
              ),
            if (total != null)
              _row(
                Icons.payments_outlined,
                context.t('total'),
                egp(total is num ? total.toStringAsFixed(0) : total),
              ),
            if (data['payment_method'] != null)
              _row(
                Icons.credit_card,
                context.t('paidVia'),
                paymentMethodLabel(data['payment_method'].toString()),
              ),
            if (Fleet.bookingSummary(data) case final fleet
                when fleet.isNotEmpty)
              _row(Icons.directions_car, context.t('cars'), fleet),
            if (_paymentStatusKey(data) case final key?)
              _row(Icons.receipt_long, context.t('payment'), context.t(key)),
            if (pickupLoc != null)
              _row(
                Icons.place,
                context.t('from'),
                addressLabel(pickupLoc.address),
              ),
            if (dropoffLoc != null)
              _row(
                Icons.flag,
                context.t('to'),
                addressLabel(dropoffLoc.address),
              ),
            if (hasChauffeur) ...[
              _row(
                Icons.person,
                context.t('chauffeur'),
                (data['chauffeurName'] ?? '').toString(),
              ),
              if ((data['chauffeurPhone'] ?? '').toString().isNotEmpty)
                _row(
                  Icons.phone,
                  context.t('driverPhone'),
                  data['chauffeurPhone'].toString(),
                ),
            ],
            if (tripStatus.isNotEmpty)
              _row(Icons.route, context.t('trip'), statusLabel(tripStatus)),
            if (hasStartKm)
              _row(Icons.speed, context.t('pickupKm'), startKm.toString()),
            if (hasEndKm)
              _row(Icons.speed, context.t('returnKm'), endKm.toString()),
            if (drivenKm != null && allowedKm != null)
              _row(
                Icons.straighten,
                context.t('distance'),
                tr(
                  'kmDrivenAllowed',
                  args: {'driven': '$drivenKm', 'allowed': '$allowedKm'},
                ),
              ),
            if (extraKm != null && extraKm > 0)
              _row(
                Icons.add_road,
                context.t('extraKm'),
                tr(
                  'extraKmRate',
                  args: {
                    'km': '$extraKm',
                    'rate': KmBillingService.extraKmRateEgp.toStringAsFixed(0),
                  },
                ),
              ),
            if (extraKmCharge != null && extraKmCharge > 0)
              _row(
                Icons.receipt_long,
                context.t('extraKmCharge'),
                egp(extraKmCharge),
              ),
            if (finalAmount != null && hasEndKm)
              _row(
                Icons.payments,
                context.t('finalTotal'),
                egp(
                  finalAmount is num
                      ? finalAmount.toStringAsFixed(0)
                      : finalAmount,
                ),
              ),
            if (extraKmCharge != null &&
                extraKmCharge > 0 &&
                data['extraKmPaymentStatus'] != null)
              _row(
                Icons.account_balance_wallet_outlined,
                context.t('extraKmStatus'),
                extraKmPaymentStatusLabel(data),
              ),
            if (isSigned)
              _row(Icons.verified, tr('rentalAgreement'), tr('signedEmailed')),
            if (hasPickupVideo || hasReturnVideo) ...[
              const SizedBox(height: 8),
              Text(
                tr('conditionVideos'),
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              ConditionVideoChips(booking: data, carName: carName),
            ],
            const SizedBox(height: 12),
            ActionButtonRow(
              children: [
                if (_canPayOnline(data))
                  ElevatedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PaymobCheckoutScreen(
                          bookingId: bookingId,
                          amount:
                              (data['total_amount'] as num?)?.toDouble() ?? 0,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.payment, size: 18),
                    label: Text(context.t('payNow')),
                  ),
                if (pickupLoc != null)
                  OutlinedButton.icon(
                    onPressed: () =>
                        MapsLauncher.openDirections(destination: pickupLoc),
                    icon: const Icon(Icons.directions, size: 18),
                    label: Text(context.t('directions')),
                  ),
                if (canTrack)
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TrackTripScreen(
                            bookingId: bookingId,
                            bookingData: data,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.map, size: 18),
                    label: Text(context.t('trackTrip')),
                  ),
                if (hasChauffeur &&
                    (data['chauffeurPhone'] ?? '').toString().isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () => WhatsAppService.messageChauffeur(
                      phone: data['chauffeurPhone'].toString(),
                      carName: carName,
                      bookingId: bookingId,
                    ),
                    icon: const Icon(
                      Icons.chat_bubble_outline,
                      size: 18,
                      color: Color(0xFF25D366),
                    ),
                    label: Text(context.t('whatsapp')),
                  ),
                if (hasChauffeur &&
                    (data['chauffeurPhone'] ?? '').toString().isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () => MapsLauncher.callPhone(
                      data['chauffeurPhone'].toString(),
                    ),
                    icon: const Icon(Icons.call, size: 18),
                    label: Text(context.t('call')),
                  ),
                if (!isSigned && canRecordStart)
                  ElevatedButton.icon(
                    onPressed: () async {
                      final ok = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RentalAgreementScreen(
                            bookingId: bookingId,
                            bookingData: data,
                          ),
                        ),
                      );
                      if (ok == true && context.mounted) {
                        ScaffoldMessenger.of(context)
                            .showInfo(context.t('agreementSigned'));
                      }
                    },
                    icon: const Icon(Icons.assignment_turned_in, size: 18),
                    label: Text(context.t('signAgreement')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                if (isSigned && canRecordStart)
                  ElevatedButton.icon(
                    onPressed: () async {
                      final ok = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OdometerCaptureScreen(
                            bookingId: bookingId,
                            bookingData: data,
                            mode: OdometerCaptureMode.start,
                          ),
                        ),
                      );
                      if (ok == true && context.mounted) {
                        ScaffoldMessenger.of(context)
                            .showInfo(context.t('pickupKmRecorded'));
                      }
                    },
                    icon: const Icon(Icons.camera_alt, size: 18),
                    label: Text(context.t('recordPickupKm')),
                  ),
                if (canRecordPickupVideo)
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CarConditionCaptureScreen(
                            bookingId: bookingId,
                            mode: ConditionCaptureMode.pickup,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.videocam, size: 18),
                    label: Text(context.t('conditionVideoPickup')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueGrey,
                      foregroundColor: Colors.white,
                    ),
                  ),
                if (canRecordEnd)
                  ElevatedButton.icon(
                    onPressed: () async {
                      final ok = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OdometerCaptureScreen(
                            bookingId: bookingId,
                            bookingData: data,
                            mode: OdometerCaptureMode.end,
                          ),
                        ),
                      );
                      if (ok == true && context.mounted) {
                        ScaffoldMessenger.of(context)
                            .showInfo(context.t('returnKmRecorded'));
                      }
                    },
                    icon: const Icon(Icons.camera_enhance, size: 18),
                    label: Text(context.t('recordReturnKm')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.black,
                    ),
                  ),
                if (canRecordReturnVideo)
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CarConditionCaptureScreen(
                            bookingId: bookingId,
                            mode: ConditionCaptureMode.returnMode,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.videocam, size: 18),
                    label: Text(context.t('conditionVideoReturn')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueGrey,
                      foregroundColor: Colors.white,
                    ),
                  ),
                if (canCancel)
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
                if (canReview)
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ReviewBookingScreen(
                            bookingId: bookingId,
                            bookingData: data,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.star_outline, size: 18),
                    label: Text(context.t('rateCar')),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Translation key for a payment that still needs attention, or null
  /// when it's settled (paid) or simply due at pickup (cash).
  static String? _paymentStatusKey(Map<String, dynamic> data) =>
      switch (data['payment_status']) {
        'awaiting_verification' => 'paymentAwaitingCheck',
        'rejected' => 'paymentRejected',
        'unpaid' => 'paymentUnpaid',
        'failed' => 'paymentFailed',
        _ => null,
      };

  /// An online (Paymob) booking whose payment hasn't gone through yet.
  static bool _canPayOnline(Map<String, dynamic> data) =>
      data['payment_method'] == 'paymob' &&
      (data['payment_status'] == 'unpaid' ||
          data['payment_status'] == 'failed') &&
      data['status'] == 'pending';

  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.grey),
          const SizedBox(width: 8),
          Text('$label: ', style: const TextStyle(color: Colors.grey)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
