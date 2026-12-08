import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/mvvm/view_model_builder.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/utils/navigation.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/language_picker.dart';
import '../../../core/widgets/load_more.dart';
import '../../../core/widgets/skeleton_list.dart';
import '../view_models/manage_bookings_view_model.dart';
import '../widgets/admin_booking_card.dart';
import 'new_booking_screen.dart';

/// Admin: every booking, newest first, loading more as the admin scrolls.
class ManageBookingsScreen extends StatelessWidget {
  const ManageBookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(context.t('manageBookingsTitle')),
        backgroundColor: Colors.black,
        actions: const [
          LanguageToggleButton(dark: true, showText: false),
          SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: context.t('newBooking'),
        backgroundColor: Colors.orange,
        child: const Icon(Icons.add, color: Colors.black),
        onPressed: () => openPage(context, const NewBookingScreen()),
      ),
      body: RefreshIndicator(
        onRefresh: liveDataRefresh,
        child: ViewModelBuilder<ManageBookingsViewModel>(
          create: ManageBookingsViewModel.new,
          builder: (context, vm) => _BookingList(vm: vm),
        ),
      ),
    );
  }
}

class _BookingList extends StatelessWidget {
  const _BookingList({required this.vm});

  final ManageBookingsViewModel vm;

  @override
  Widget build(BuildContext context) {
    if (vm.error != null) {
      return ErrorView(
        error: vm.error,
        message: tr('errorLoadingBookings'),
        dark: true,
      );
    }
    if (vm.isLoading) return const SkeletonList(itemHeight: 110, dark: true);
    if (vm.items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 400,
            child: Center(
              child: Text(
                context.t('noRecentBookings'),
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      );
    }

    final bottomPad = MediaQuery.viewPaddingOf(context).bottom;
    final bookings = vm.items;
    return LoadMoreListener(
      onLoadMore: vm.loadMore,
      child: ListCascade(
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, 16, 16, 80 + bottomPad),
          itemCount: bookings.length + 1,
          itemBuilder: (context, index) {
            if (index == bookings.length) {
              return LoadMoreFooter(isLoadingMore: vm.isLoadingMore);
            }
            final booking = bookings[index];
            return FadeSlideIn(
              key: ValueKey(booking.id),
              index: index,
              child: AdminBookingCard(
                booking: booking,
                onDelete: () => _confirmDelete(context, booking.id),
              ),
            );
          },
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, String id) {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: Colors.grey.shade900,
          title: Text(
            context.t('delete'),
            style: const TextStyle(color: Colors.white),
          ),
          content: Text(
            context.t('cannotBeUndone'),
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(context.t('cancel')),
            ),
            TextButton(
              onPressed: () async {
                try {
                  await vm.deleteBooking(id);
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showError(e);
                  }
                }
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: Text(
                context.t('delete'),
                style: const TextStyle(color: Colors.red),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
