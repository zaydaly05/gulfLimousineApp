import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/language_picker.dart';
import '../../../core/widgets/skeleton_list.dart';
import '../view_models/complimentary_rentals_view_model.dart';
import '../widgets/gift_card.dart';
import '../widgets/gift_totals_header.dart';
import 'add_complimentary_rental_screen.dart';

class ComplimentaryRentalsScreen extends StatefulWidget {
  const ComplimentaryRentalsScreen({super.key});

  @override
  State<ComplimentaryRentalsScreen> createState() =>
      _ComplimentaryRentalsScreenState();
}

class _ComplimentaryRentalsScreenState
    extends State<ComplimentaryRentalsScreen> {
  final _vm = ComplimentaryRentalsViewModel();

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  Future<void> _setStatus(
    String id,
    Map<String, dynamic> data,
    String status,
  ) async {
    await _vm.setStatus(id, data, status);

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showInfo(status == 'completed' ? tr('giftEnded') : tr('giftCancelled'));
  }

  Future<void> _delete(String id, Map<String, dynamic> data) async {
    final confirmed = await showConfirmDialog(
      context,
      title: tr('deleteRecord'),
      message: tr('removeThisComplimentaryRentalFrom'),
      confirmLabel: tr('delete'),
      confirmColor: Colors.red,
      dark: true,
    );
    if (!confirmed) return;

    await _vm.delete(id, data);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(context.t('complimentaryTitle')),
        actions: const [
          LanguageToggleButton(dark: true, showText: false),
          SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.orange,
        icon: const Icon(Icons.card_giftcard, color: Colors.black),
        label: Text(
          tr('grantCar'),
          style: const TextStyle(color: Colors.black),
        ),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const AddComplimentaryRentalScreen(),
            ),
          );
        },
      ),
      body: RefreshIndicator(
        onRefresh: liveDataRefresh,
        child: ListenableBuilder(
          listenable: _vm,
          builder: (context, _) {
            if (_vm.isLoading) {
              return const SkeletonList(itemHeight: 120, dark: true);
            }
            if (_vm.error != null) {
              return ErrorView(
                error: _vm.error,
                message: tr('couldNotLoadComplimentaryRentals'),
                dark: true,
              );
            }
            if (_vm.gifts.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    tr('noComplimentaryOrGiftCars'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
              );
            }
            return _giftList(_vm.summary);
          },
        ),
      ),
    );
  }

  Widget _giftList(GiftSummary summary) {
    final bottomPad = MediaQuery.viewPaddingOf(context).bottom;
    return ListCascade(
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 88 + bottomPad),
        itemCount: summary.visible.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return GiftTotalsHeader(
              summary: summary,
              period: _vm.period,
              onPersonChanged: (key) => _vm.selectedPersonKey = key,
              onPeriodChanged: (period) => _vm.period = period,
            );
          }

          final doc = summary.visible[index - 1];
          final gift = doc.data();
          return FadeSlideIn(
            key: ValueKey(doc.id),
            index: index,
            child: GiftCard(
              id: doc.id,
              gift: gift,
              overdue: _vm.isOverdue(gift),
              onCancel: () => _setStatus(doc.id, gift, 'cancelled'),
              onEnd: () => _setStatus(doc.id, gift, 'completed'),
              onDelete: () => _delete(doc.id, gift),
            ),
          );
        },
      ),
    );
  }
}
