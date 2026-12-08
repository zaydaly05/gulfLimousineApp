import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../data/auth_repository.dart';
import '../../../data/booking_repository.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../utils/booking_fields.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/utils/safe_insets.dart';
import '../widgets/booking_card.dart';
import '../../../core/widgets/skeleton_list.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  // Streams are created once (late = on first use), not in build():
  // a rebuild (e.g. language change) would otherwise reopen the
  // Firestore listener and flash the loading spinner.
  final _bookingsStream = _forCurrentUser(
    (user) => BookingRepository.instance.watchForUser(user.uid),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.t('myBookings'))),
      body: RefreshIndicator(
        onRefresh: liveDataRefresh,
        child: StreamBuilder<QuerySnapshot>(
          stream: _bookingsStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SkeletonList(itemHeight: 96);
            }

            if (snapshot.hasError) {
              return const _BookingsFallbackByEmail();
            }

            final docs = sortedByCreatedAtDesc(
              snapshot.data?.docs ?? const <QueryDocumentSnapshot>[],
            );
            if (docs.isEmpty) {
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
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data() as Map<String, dynamic>;
                  // Keyed by booking id: live updates don't replay it.
                  return FadeSlideIn(
                    key: ValueKey(doc.id),
                    index: index,
                    child: BookingCard(bookingId: doc.id, data: data),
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

class _BookingsFallbackByEmail extends StatefulWidget {
  const _BookingsFallbackByEmail();

  @override
  State<_BookingsFallbackByEmail> createState() =>
      _BookingsFallbackByEmailState();
}

class _BookingsFallbackByEmailState extends State<_BookingsFallbackByEmail> {
  // Streams are created once (late = on first use), not in build():
  // a rebuild (e.g. language change) would otherwise reopen the
  // Firestore listener and flash the loading spinner.
  final _bookingsStream = _forCurrentUser(
    (user) => user.email == null
        ? const Stream.empty()
        : BookingRepository.instance.watchForEmail(user.email!),
  );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: _bookingsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SkeletonList(itemHeight: 96);
        }
        final docs = sortedByCreatedAtDesc(
          snapshot.data?.docs ?? const <QueryDocumentSnapshot>[],
        );
        if (docs.isEmpty) {
          return const _EmptyBookings();
        }
        return ListCascade(
          child: ListView.builder(
            padding: EdgeInsets.all(16).withSafeBottom(context),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              return FadeSlideIn(
                key: ValueKey(doc.id),
                index: index,
                child: BookingCard(bookingId: doc.id, data: data),
              );
            },
          ),
        );
      },
    );
  }
}

/// [open]s a bookings stream for the signed-in user; empty when signed out.
Stream<QuerySnapshot> _forCurrentUser(
  Stream<QuerySnapshot> Function(User user) open,
) {
  final user = AuthRepository.instance.currentUser;
  return user == null ? const Stream.empty() : open(user);
}
