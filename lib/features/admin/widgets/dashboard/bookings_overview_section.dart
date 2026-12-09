import 'package:flutter/material.dart';

import '../../../../core/l10n/locale_service.dart';
import '../../../../core/utils/navigation.dart';
import '../../../../data/firestore_repository.dart';
import '../../../bookings/utils/booking_fields.dart';
import '../../../bookings/views/edit_booking_screen.dart';
import '../../../bookings/views/manage_bookings.dart';
import '../../view_models/admin_dashboard_view_model.dart';
import 'dashboard_card.dart';

/// The stat grid (cars, bookings, users, revenue, extra-km) plus the list of
/// bookings with an unpaid extra-km charge.
class BookingsOverviewSection extends StatelessWidget {
  const BookingsOverviewSection({super.key, required this.vm});

  final AdminDashboardViewModel vm;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final extraKm = vm.extraKm;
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
                DashboardCard(
                  title: context.t('totalCars'),
                  count: vm.carCount ?? 0,
                  icon: Icons.directions_car,
                ),
                DashboardCard(
                  title: context.t('bookings'),
                  count: vm.bookingCount ?? 0,
                  icon: Icons.calendar_today,
                ),
                DashboardCard(
                  title: context.t('users'),
                  count: vm.userCount ?? 0,
                  icon: Icons.people,
                ),
                DashboardCard(
                  title: context.t('revenuePaid'),
                  value: egp(vm.revenuePaid ?? 0),
                  icon: Icons.attach_money,
                ),
                DashboardCard(
                  title: context.t('pendingExtraKm'),
                  count: extraKm.pendingCount,
                  icon: Icons.pending_actions,
                ),
                DashboardCard(
                  title: context.t('extraKmCollected'),
                  value: egp(extraKm.paidAmount),
                  icon: Icons.add_road,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _PendingExtraKmList(pending: vm.pendingExtraKm, stats: extraKm),
          ],
        );
      },
    );
  }
}

/// Up to three bookings whose extra-km charge is still unpaid.
class _PendingExtraKmList extends StatelessWidget {
  const _PendingExtraKmList({required this.pending, required this.stats});

  final List<JsonQueryDocumentSnapshot> pending;
  final ExtraKmDashboardStats stats;

  @override
  Widget build(BuildContext context) {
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

  Widget _tile(BuildContext context, JsonQueryDocumentSnapshot doc) {
    final data = doc.data();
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
