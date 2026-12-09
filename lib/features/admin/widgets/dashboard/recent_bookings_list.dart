import 'package:flutter/material.dart';

import '../../../../core/l10n/locale_service.dart';
import '../../../../core/motion/motion.dart';
import '../../../../core/widgets/skeleton_list.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../data/firestore_repository.dart';
import '../../../bookings/utils/booking_fields.dart';
import '../../view_models/admin_dashboard_view_model.dart';

/// The five newest bookings, with their status.
class RecentBookingsList extends StatelessWidget {
  const RecentBookingsList({super.key, required this.vm});

  final AdminDashboardViewModel vm;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.t('recentBookings'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        ListenableBuilder(
          listenable: vm,
          builder: (context, _) {
            final docs = vm.recentBookings;
            if (docs == null) {
              return const SkeletonList(itemHeight: 64, embedded: true);
            }
            return ListCascade(
              child: Column(
                children: [
                  for (var i = 0; i < docs.length; i++)
                    FadeSlideIn(
                      key: ValueKey(docs[i].id),
                      index: i,
                      child: _tileFor(docs[i]),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

Widget _tileFor(JsonQueryDocumentSnapshot doc) {
  final data = doc.data();
  final extraLabel = bookingHasExtraKmCharge(data)
      ? ' · ${extraKmPaymentStatusLabel(data)}'
      : '';
  return _RecentBookingTile(
    name: resolveBookingName(data),
    car: resolveBookingCar(data),
    date: resolveBookingDateLabel(data),
    status: '${(data['status'] ?? 'pending').toString()}$extraLabel',
  );
}

class _RecentBookingTile extends StatelessWidget {
  const _RecentBookingTile({
    required this.name,
    required this.car,
    required this.date,
    required this.status,
  });

  final String name;
  final String car;
  final String date;
  final String status;

  Color get _statusColor {
    final s = status.toLowerCase();
    if (s.contains('paid') || s.contains('confirmed')) return Colors.green;
    if (s.contains('cancelled') || s.contains('failed')) return Colors.red;
    return Colors.orange;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Colors.orange,
          child: Icon(Icons.person, color: Colors.black),
        ),
        title: Text(name),
        subtitle: Text('$car · $status'),
        trailing: date.isNotEmpty
            ? Text(
                date,
                style: const TextStyle(color: Colors.orange, fontSize: 12),
              )
            : StatusPill(label: status, color: _statusColor),
      ),
    );
  }
}
