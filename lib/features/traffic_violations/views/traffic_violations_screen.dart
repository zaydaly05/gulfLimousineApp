import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/language_picker.dart';
import '../../../core/widgets/skeleton_list.dart';
import '../../bookings/utils/booking_fields.dart';
import '../services/traffic_violation_filter.dart';
import '../services/traffic_violation_service.dart';
import '../widgets/pick_rental_sheet.dart';
import '../widgets/traffic_violations_admin_panel.dart';
import '../widgets/violation_card.dart';
import '../widgets/violations_header.dart';

class TrafficViolationsScreen extends StatefulWidget {
  const TrafficViolationsScreen({super.key});

  @override
  State<TrafficViolationsScreen> createState() =>
      _TrafficViolationsScreenState();
}

class _TrafficViolationsScreenState extends State<TrafficViolationsScreen> {
  // Created once, not in build(): rebuilding it on every setState would
  // reopen the Firestore listener and flash the loading spinner.
  final _violationsStream = TrafficViolationService.watchAll();
  var _filter = const TrafficViolationFilter();

  Future<void> _addFromPicker() async {
    final picked = await showModalBottomSheet<PickedRental>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.grey.shade900,
      builder: (_) => const PickRentalSheet(),
    );
    if (picked == null || !mounted) return;
    await TrafficViolationsAdminPanel.openAddDialog(
      context: context,
      sourceType: picked.sourceType,
      rentalId: picked.rentalId,
      rentalData: picked.rentalData,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(context.t('trafficViolationsTitle')),
        actions: const [
          LanguageToggleButton(dark: true, showText: false),
          SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.orange,
        icon: const Icon(Icons.add, color: Colors.black),
        label: Text(
          tr('addViolation'),
          style: const TextStyle(color: Colors.black),
        ),
        onPressed: _addFromPicker,
      ),
      body: RefreshIndicator(
        onRefresh: liveDataRefresh,
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _violationsStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SkeletonList(itemHeight: 150, dark: true);
            }
            if (snapshot.hasError) {
              return ErrorView(
                error: snapshot.error,
                message: tr('couldNotLoadTrafficViolations'),
                dark: true,
              );
            }

            final docs = List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
              snapshot.data?.docs ?? [],
            )..sort(compareCreatedAtDesc);
            final paidTotal = docs.fold<double>(0, (total, doc) {
              final data = doc.data();
              if ((data['status'] ?? '') != 'paid') return total;
              return total + TrafficViolationService.amountOf(data);
            });
            final visible = docs
                .where((doc) => _filter.matches(doc.data()))
                .toList();

            return ListCascade(
              child: ListView.builder(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 88 + bottomPad),
                itemCount: visible.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return ViolationsHeader(
                      pendingTotal: TrafficViolationService.pendingTotal(docs),
                      paidTotal: paidTotal,
                      filter: _filter,
                      onFilterChanged: (f) => setState(() => _filter = f),
                      nothingMatches: visible.isEmpty,
                    );
                  }
                  final doc = visible[index - 1];
                  return FadeSlideIn(
                    key: ValueKey(doc.id),
                    index: index,
                    child: ViolationCard(id: doc.id, data: doc.data()),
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
