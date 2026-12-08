import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../data/booking_repository.dart';
import '../../../core/l10n/locale_service.dart';
import '../../complimentary/services/complimentary_rental_service.dart';
import '../services/traffic_violation_service.dart';
import '../../bookings/utils/booking_fields.dart';

/// A rental the admin picked to attach a ticket to.
class PickedRental {
  final String sourceType;
  final String rentalId;
  final Map<String, dynamic> rentalData;

  const PickedRental({
    required this.sourceType,
    required this.rentalId,
    required this.rentalData,
  });
}

class PickRentalSheet extends StatefulWidget {
  const PickRentalSheet({super.key});

  @override
  State<PickRentalSheet> createState() => _PickRentalSheetState();
}

class _PickRentalSheetState extends State<PickRentalSheet> {
  String sourceType = TrafficViolationService.sourceBooking;
  String? rentalId;
  Map<String, dynamic>? rentalData;

  // Re-created only when the rental type changes, not when a rental is picked.
  late Stream<QuerySnapshot> _rentalsStream = _rentalsFor(sourceType);

  static Stream<QuerySnapshot> _rentalsFor(String sourceType) =>
      sourceType == TrafficViolationService.sourceGift
      ? ComplimentaryRentalService.collection.snapshots()
      : BookingRepository.instance.watchAll();

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('whichRentalIsThisViolation'),
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: sourceType,
            dropdownColor: Colors.grey.shade900,
            style: TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: tr('type2'),
              labelStyle: TextStyle(color: Colors.white70),
            ),
            items: [
              DropdownMenuItem(
                value: TrafficViolationService.sourceBooking,
                child: Text(tr('paidRental')),
              ),
              DropdownMenuItem(
                value: TrafficViolationService.sourceGift,
                child: Text(tr('giftComplimentary')),
              ),
            ],
            onChanged: (v) {
              if (v == null) return;
              setState(() {
                sourceType = v;
                _rentalsStream = _rentalsFor(v);
                rentalId = null;
                rentalData = null;
              });
            },
          ),
          const SizedBox(height: 12),
          StreamBuilder<QuerySnapshot>(
            stream: _rentalsStream,
            builder: (context, snapshot) {
              final docs = List<QueryDocumentSnapshot>.from(
                snapshot.data?.docs ?? [],
              );
              docs.sort(compareCreatedAtDesc);
              final limited = docs.take(80).toList();
              if (limited.isEmpty) {
                return Text(
                  tr('noRentalsFoundForThis'),
                  style: TextStyle(color: Colors.white70),
                );
              }
              return DropdownButtonFormField<String>(
                key: ValueKey(sourceType),
                initialValue: rentalId,
                dropdownColor: Colors.grey.shade900,
                style: const TextStyle(color: Colors.white),
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: tr('customerCar'),
                  labelStyle: TextStyle(color: Colors.white70),
                ),
                items: limited.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final name = sourceType == TrafficViolationService.sourceGift
                      ? (data['recipientName'] ?? tr('guest')).toString()
                      : resolveBookingName(data);
                  final car = resolveBookingCar(data);
                  return DropdownMenuItem(
                    value: doc.id,
                    child: Text('$name · $car'),
                  );
                }).toList(),
                onChanged: (id) {
                  if (id == null) return;
                  final doc = limited.firstWhere((d) => d.id == id);
                  setState(() {
                    rentalId = id;
                    rentalData = doc.data() as Map<String, dynamic>;
                  });
                },
              );
            },
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            onPressed: rentalId == null || rentalData == null
                ? null
                : () {
                    Navigator.pop(
                      context,
                      PickedRental(
                        sourceType: sourceType,
                        rentalId: rentalId!,
                        rentalData: rentalData!,
                      ),
                    );
                  },
            child: Text(tr('continue'), style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
