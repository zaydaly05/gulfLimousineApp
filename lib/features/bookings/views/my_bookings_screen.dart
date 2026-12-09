import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/mvvm/view_model_builder.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/widgets/skeleton_list.dart';
import '../view_models/my_bookings_view_model.dart';
import '../widgets/booking_card.dart';

/// The customer's bookings, newest first.
class MyBookingsScreen extends StatelessWidget {
  const MyBookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.t('myBookings'))),
      body: RefreshIndicator(
        onRefresh: liveDataRefresh,
        child: ViewModelBuilder<MyBookingsViewModel>(
          create: MyBookingsViewModel.forCurrentUser,
          builder: (context, vm) {
            if (vm.isLoading) return const SkeletonList(itemHeight: 96);
            final bookings = vm.bookings;
            if (bookings.isEmpty) {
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
                itemCount: bookings.length,
                itemBuilder: (context, index) {
                  final booking = bookings[index];
                  // Keyed by booking id: live updates don't replay it.
                  return FadeSlideIn(
                    key: ValueKey(booking.id),
                    index: index,
                    child: BookingCard(
                      bookingId: booking.id,
                      data: booking.data,
                    ),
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
