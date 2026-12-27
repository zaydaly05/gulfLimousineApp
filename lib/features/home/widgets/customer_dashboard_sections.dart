import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/skeleton_list.dart';
import '../../../core/widgets/status_colors.dart';
import '../../../core/widgets/status_pill.dart';
import '../../bookings/utils/booking_fields.dart';
import '../../bookings/views/my_bookings_screen.dart';
import '../../fleet/views/favorites_screen.dart';
import '../../traffic_violations/view_models/my_tickets_view_model.dart';
import '../../traffic_violations/views/my_traffic_violations_screen.dart';
import '../view_models/customer_dashboard_view_model.dart';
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
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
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
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.workspace_premium_outlined,
                color: AppTheme.accent,
                size: 18,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  context.t('luxuryTagline'),
                  style: const TextStyle(
                    color: AppTheme.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const LimousineDrive(),
        ],
      ),
    );
  }
}

class UserStatsSection extends StatelessWidget {
  final CustomerDashboardViewModel vm;
  final VoidCallback onCarsTap;
  final VoidCallback onBookingsTap;

  const UserStatsSection({
    super.key,
    required this.vm,
    required this.onCarsTap,
    required this.onBookingsTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) => Row(
        children: [
          Expanded(
            child: FadeSlideIn(
              index: 0,
              child: UserStatCard(
                title: context.t('bookings'),
                icon: Icons.calendar_today_outlined,
                accent: AppTheme.accent,
                value: vm.bookingCount,
                onTap: onBookingsTap,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FadeSlideIn(
              index: 1,
              child: UserStatCard(
                title: context.t('favorites'),
                icon: Icons.favorite_outline,
                accent: Colors.black,
                value: vm.favoriteCount,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FavoritesScreen()),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FadeSlideIn(
              index: 2,
              child: UserStatCard(
                title: context.t('cars'),
                icon: Icons.directions_car_outlined,
                accent: AppTheme.accent,
                value: vm.availableCarCount,
                onTap: onCarsTap,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RecentBookingsSection extends StatelessWidget {
  final CustomerDashboardViewModel vm;

  const RecentBookingsSection({super.key, required this.vm});

  @override
  Widget build(BuildContext context) {
    if (!vm.canSeeBookings) {
      return Text(context.t('signInBookings'));
    }

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final docs = vm.recentBookings;
        if (docs == null) {
          return const SkeletonList(itemHeight: 72, embedded: true);
        }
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
                  title: Text(
                    resolveBookingCar(data),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(resolveBookingDateLabel(data)),
                  trailing: StatusPill(
                    label: statusLabel,
                    color: bookingStatusColor(rawStatus),
                  ),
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

/// Unpaid tickets the customer can pay in the app, linking to them.
class UserTrafficTicketsBanner extends StatefulWidget {
  const UserTrafficTicketsBanner({super.key});

  @override
  State<UserTrafficTicketsBanner> createState() =>
      _UserTrafficTicketsBannerState();
}

class _UserTrafficTicketsBannerState extends State<UserTrafficTicketsBanner> {
  final _vm = MyTicketsViewModel.forCurrentUser();

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final (:count, :total) = _vm.dueOnline;
        if (count == 0) return const SizedBox.shrink();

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
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            context.t(
                              'unpaidTickets',
                              args: {
                                'count': '$count',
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
  }
}
