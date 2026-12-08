import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/language_picker.dart';
import '../../../core/widgets/skeleton_list.dart';
import '../view_models/traffic_violations_view_model.dart';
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
  final _vm = TrafficViolationsViewModel();

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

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
        child: ListenableBuilder(
          listenable: _vm,
          builder: (context, _) {
            if (_vm.isLoading) {
              return const SkeletonList(itemHeight: 150, dark: true);
            }
            if (_vm.error != null) {
              return ErrorView(
                error: _vm.error,
                message: tr('couldNotLoadTrafficViolations'),
                dark: true,
              );
            }
            final visible = _vm.visible;

            return ListCascade(
              child: ListView.builder(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 88 + bottomPad),
                itemCount: visible.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return ViolationsHeader(
                      pendingTotal: _vm.pendingTotal,
                      paidTotal: _vm.paidTotal,
                      filter: _vm.filter,
                      onFilterChanged: (f) => _vm.filter = f,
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
