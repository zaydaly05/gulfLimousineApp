import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/skeleton_list.dart';
import '../../../data/booking_repository.dart';
import '../../../data/car_repository.dart';
import '../../bookings/utils/booking_fields.dart';
import '../../bookings/views/my_bookings_screen.dart';
import '../../fleet/services/favorites_service.dart';
import '../../fleet/views/favorites_screen.dart';
import '../../traffic_violations/services/traffic_violation_service.dart';
import '../../traffic_violations/views/my_traffic_violations_screen.dart';
import 'user_stat_card.dart';

class WelcomeBanner extends StatelessWidget {
  final String name;
  final String email;

  const WelcomeBanner({super.key, required this.name, required this.email});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF000000), Color(0xFF333333)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.t('welcomeBack'),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (email.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              email,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 13,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            context.t('luxuryTagline'),
            style: const TextStyle(color: AppTheme.accent, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

/// Bookings of the signed-in user, by uid when known, otherwise by email.
Stream<QuerySnapshot<Map<String, dynamic>>>? _userBookingsQuery(
  String? userId,
  String email,
) {
  final bookings = BookingRepository.instance;
  if (userId != null) return bookings.watchForUser(userId);
  if (email.isNotEmpty) return bookings.watchForEmail(email);
  return null;
}

class UserStatsSection extends StatefulWidget {
  final String? userId;
  final String email;
  final VoidCallback onCarsTap;
  final VoidCallback onBookingsTap;

  const UserStatsSection({
    super.key,
    required this.userId,
    required this.email,
    required this.onCarsTap,
    required this.onBookingsTap,
  });

  @override
  State<UserStatsSection> createState() => _UserStatsSectionState();
}

class _UserStatsSectionState extends State<UserStatsSection> {
  // Created once so parent rebuilds (refresh, locale change) don't
  // re-subscribe and flash empty values.
  late final _bookingsStream = _userBookingsQuery(widget.userId, widget.email);
  late final _favoritesStream = FavoritesService.watchFavoriteIds();
  late final _availableCarsStream = CarRepository.instance.watchAvailable();

  @override
  Widget build(BuildContext context) {
    // Each card listens only to its own stream, so one count changing
    // doesn't rebuild the other two.
    return Row(
      children: [
        Expanded(
          child: FadeSlideIn(
            index: 0,
            child: StreamBuilder<QuerySnapshot>(
              stream: _bookingsStream,
              builder: (context, snapshot) => UserStatCard(
                title: context.t('bookings'),
                icon: Icons.calendar_today_outlined,
                accent: AppTheme.accent,
                value: statCount(snapshot, (d) => d.docs.length),
                onTap: widget.onBookingsTap,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FadeSlideIn(
            index: 1,
            child: StreamBuilder<Set<String>>(
              stream: _favoritesStream,
              builder: (context, snapshot) => UserStatCard(
                title: context.t('favorites'),
                icon: Icons.favorite_outline,
                accent: Colors.black,
                value: statCount(snapshot, (d) => d.length),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FavoritesScreen()),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FadeSlideIn(
            index: 2,
            child: StreamBuilder<QuerySnapshot>(
              stream: _availableCarsStream,
              builder: (context, snapshot) => UserStatCard(
                title: context.t('cars'),
                icon: Icons.directions_car_outlined,
                accent: AppTheme.accent,
                value: statCount(snapshot, (d) => d.docs.length),
                onTap: widget.onCarsTap,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class RecentBookingsSection extends StatefulWidget {
  final String? userId;
  final String email;

  const RecentBookingsSection({
    super.key,
    required this.userId,
    required this.email,
  });

  @override
  State<RecentBookingsSection> createState() => _RecentBookingsState();
}

class _RecentBookingsState extends State<RecentBookingsSection> {
  late final _stream = _userBookingsQuery(widget.userId, widget.email);

  /// Newest first. Sorted on the client because a server-side orderBy on
  /// another field would need a composite index.
  static List<QueryDocumentSnapshot<Map<String, dynamic>>> _latest(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final sorted = [...docs]
      ..sort((a, b) {
        final aDate = a.data()['createdAt'];
        final bDate = b.data()['createdAt'];
        if (aDate is! Timestamp && bDate is! Timestamp) return 0;
        if (aDate is! Timestamp) return 1;
        if (bDate is! Timestamp) return -1;
        return bDate.compareTo(aDate);
      });
    return sorted.take(5).toList();
  }

  @override
  Widget build(BuildContext context) {
    final stream = _stream;
    if (stream == null) {
      return Text(context.t('signInBookings'));
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SkeletonList(itemHeight: 72, embedded: true);
        }
        final docs = _latest(snapshot.data?.docs ?? []);
        if (docs.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              context.t('noRecentBookings'),
              textAlign: TextAlign.center,
            ),
          );
        }

        return Column(
          children: docs.indexed.map((entry) {
            final (index, doc) = entry;
            final data = doc.data();
            final rawStatus = (data['status'] ?? 'pending').toString();
            final statusLabel = context.t(rawStatus.toLowerCase());
            return FadeSlideIn(
              key: ValueKey(doc.id),
              index: index,
              child: Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.accent.withValues(alpha: 0.2),
                    child: const Icon(
                      Icons.directions_car,
                      color: AppTheme.accent,
                    ),
                  ),
                  title: Text(resolveBookingCar(data)),
                  subtitle: Text(
                    '${resolveBookingDateLabel(data)} · $statusLabel',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MyBookingsScreen()),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class UserTrafficTicketsBanner extends StatefulWidget {
  final String? userId;
  final String email;

  const UserTrafficTicketsBanner({
    super.key,
    required this.userId,
    required this.email,
  });

  @override
  State<UserTrafficTicketsBanner> createState() =>
      _UserTrafficTicketsBannerState();
}

class _UserTrafficTicketsBannerState extends State<UserTrafficTicketsBanner> {
  // Both listeners are created once. Building the inner one inside the outer
  // builder reopened it on every update of the outer stream.
  late final _byIdStream = widget.userId == null
      ? Stream<QuerySnapshot<Map<String, dynamic>>>.empty()
      : TrafficViolationService.watchForUserId(widget.userId!);
  late final _byEmailStream = widget.email.isEmpty
      ? Stream<QuerySnapshot<Map<String, dynamic>>>.empty()
      : TrafficViolationService.watchForEmail(widget.email);

  @override
  Widget build(BuildContext context) {
    if (widget.userId == null && widget.email.isEmpty) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _byIdStream,
      builder: (context, byId) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _byEmailStream,
          builder: (context, byEmail) {
            final merged = <String, Map<String, dynamic>>{};
            for (final doc in [...?byId.data?.docs, ...?byEmail.data?.docs]) {
              merged[doc.id] = doc.data();
            }
            final pending = merged.values.where((data) {
              return TrafficViolationService.isPending(data) &&
                  (data['payment_method'] ?? '') != 'cash';
            }).toList();
            if (pending.isEmpty) return const SizedBox.shrink();
            final total = pending.fold<double>(
              0,
              (value, data) => value + TrafficViolationService.amountOf(data),
            );

            return Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Material(
                color: const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MyTrafficViolationsScreen(),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(Icons.gavel, color: AppTheme.accent),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.t('trafficDue'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                context.t(
                                  'unpaidTickets',
                                  args: {
                                    'count': '${pending.length}',
                                    'amount': total.toStringAsFixed(0),
                                  },
                                ),
                                style: TextStyle(color: Colors.grey.shade700),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          context.t('pay'),
                          style: const TextStyle(
                            color: AppTheme.accent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: AppTheme.accent),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
