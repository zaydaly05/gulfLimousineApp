import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../../data/booking_repository.dart';
import '../../../../data/car_repository.dart';
import '../../../../data/payment_repository.dart';
import '../../../../data/user_repository.dart';
import '../../../../core/l10n/locale_service.dart';
import '../../../bookings/views/edit_booking_screen.dart';
import '../../../bookings/views/manage_bookings.dart';
import '../../../bookings/utils/booking_fields.dart';
import '../../../../core/utils/navigation.dart';
import 'dashboard_card.dart';

/// The stat grid (cars, bookings, users, revenue, extra-km) plus the list of
/// bookings with an unpaid extra-km charge.
class BookingsOverviewSection extends StatefulWidget {
  const BookingsOverviewSection({super.key});

  @override
  State<BookingsOverviewSection> createState() =>
      _BookingsOverviewSectionState();
}

class _BookingsOverviewSectionState extends State<BookingsOverviewSection> {
  // Streams are created once (not in build) so a rebuild never tears down
  // and re-opens the Firestore listeners behind every card.
  late final _cars = CarRepository.instance.watchAll();
  late final _users = UserRepository.instance.watchAll();
  late final _payments = PaymentRepository.instance.watchAll();
  // One bookings listener feeds the count card, both extra-km cards and the
  // pending extra-km list, so the extra-km stats are computed once per change.
  late final _bookings = BookingRepository.instance.watchAll();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: _bookings,
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? const <QueryDocumentSnapshot>[];
        final stats = computeExtraKmStats(docs);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.3,
              ),
              children: [
                _CountCard(
                  title: context.t('totalCars'),
                  stream: _cars,
                  icon: Icons.directions_car,
                ),
                DashboardCard(
                  title: context.t('bookings'),
                  count: docs.length,
                  icon: Icons.calendar_today,
                ),
                _CountCard(
                  title: context.t('users'),
                  stream: _users,
                  icon: Icons.people,
                ),
                _RevenueCard(payments: _payments),
                DashboardCard(
                  title: context.t('pendingExtraKm'),
                  count: stats.pendingCount,
                  icon: Icons.pending_actions,
                ),
                DashboardCard(
                  title: context.t('extraKmCollected'),
                  value: egp(stats.paidAmount),
                  icon: Icons.add_road,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _PendingExtraKmList(docs: docs, stats: stats),
          ],
        );
      },
    );
  }
}

/// A [DashboardCard] showing how many documents [stream] currently holds.
class _CountCard extends StatelessWidget {
  const _CountCard({
    required this.title,
    required this.stream,
    required this.icon,
  });

  final String title;
  final Stream<QuerySnapshot> stream;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snapshot) {
        final count = snapshot.data?.docs.length ?? 0;
        return DashboardCard(title: title, count: count, icon: icon);
      },
    );
  }
}

/// Sum of all payments whose status is `paid`.
class _RevenueCard extends StatelessWidget {
  const _RevenueCard({required this.payments});

  final Stream<QuerySnapshot> payments;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: payments,
      builder: (context, snapshot) {
        double total = 0;
        for (final doc in snapshot.data?.docs ?? const []) {
          final data = doc.data() as Map<String, dynamic>;
          final amount = data['amount'];
          if ((data['status'] ?? '').toString() == 'paid' && amount is num) {
            total += amount.toDouble();
          }
        }
        return DashboardCard(
          title: context.t('revenuePaid'),
          value: egp(total),
          icon: Icons.attach_money,
        );
      },
    );
  }
}

/// Up to three bookings whose extra-km charge is still unpaid.
class _PendingExtraKmList extends StatelessWidget {
  const _PendingExtraKmList({required this.docs, required this.stats});

  final List<QueryDocumentSnapshot> docs;
  final ExtraKmDashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final pending = docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return bookingHasExtraKmCharge(data) &&
          (data['extraKmPaymentStatus'] ?? '') == 'pending';
    }).toList();

    if (pending.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              context.t('pendingExtraKmPayments'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            TextButton(
              onPressed: () =>
                  openPage<void>(context, const ManageBookingsScreen()),
              child: Text(context.t('manageAll')),
            ),
          ],
        ),
        Text(
          context.t(
            'pendingBookingsCount',
            args: {
              'count': '${stats.pendingCount}',
              'amount': stats.pendingAmount.toStringAsFixed(0),
            },
          ),
          style: TextStyle(color: Colors.grey.shade700),
        ),
        const SizedBox(height: 8),
        ...pending.take(3).map((doc) => _tile(context, doc)),
      ],
    );
  }

  Widget _tile(BuildContext context, QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final km = parseKmAllowance(data);
    final charge = (km?['extraKmChargeEgp'] as num?)?.toDouble() ?? 0;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Colors.orange,
          child: Icon(Icons.speed, color: Colors.black, size: 20),
        ),
        title: Text(resolveBookingName(data)),
        subtitle: Text(
          '${resolveBookingCar(data)} · '
          '${tr('extraKmCount', args: {'n': '${km?['extraKm'] ?? 0}'})}',
        ),
        trailing: Text(
          egp(charge),
          style: const TextStyle(
            color: Colors.orange,
            fontWeight: FontWeight.bold,
          ),
        ),
        onTap: () => openPage<void>(
          context,
          EditBookingScreen(bookingId: doc.id, bookingData: data),
        ),
      ),
    );
  }
}
