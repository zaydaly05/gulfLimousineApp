import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../../core/l10n/locale_service.dart';
import '../../../../core/motion/motion.dart';
import '../../../../core/widgets/skeleton_list.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../data/booking_repository.dart';
import '../../../bookings/utils/booking_fields.dart';

/// The five newest bookings, with their status.
class RecentBookingsList extends StatefulWidget {
  const RecentBookingsList({super.key});

  @override
  State<RecentBookingsList> createState() => _RecentBookingsListState();
}

class _RecentBookingsListState extends State<RecentBookingsList> {
  late final _recent = BookingRepository.instance.watchNewest(limit: 5);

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
        StreamBuilder<QuerySnapshot>(
          stream: _recent,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const SkeletonList(itemHeight: 64, embedded: true);
            }
            final docs = snapshot.data!.docs;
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

Widget _tileFor(QueryDocumentSnapshot doc) {
  final data = doc.data() as Map<String, dynamic>;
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
