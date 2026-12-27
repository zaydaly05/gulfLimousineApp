import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/l10n/locale_service.dart';
import '../../../../core/motion/motion.dart';
import '../../../../core/utils/navigation.dart';
import '../../../../core/utils/safe_insets.dart';
import '../../../../core/widgets/biometric_settings_tile.dart';
import '../../../../core/widgets/language_picker.dart';
import '../../../auth/services/auth_navigation.dart';
import '../../../bookings/views/manage_bookings.dart';
import '../../../complimentary/views/complimentary_rentals_screen.dart';
import '../../../fleet/views/manage_cars_screen.dart';
import '../../../fleet/views/manage_chauffeurs_screen.dart';
import '../../../payments/views/payment_settings_screen.dart';
import '../../../payments/views/view_payments.dart';
import '../../../reviews/views/manage_reviews_screen.dart';
import '../../../support/views/chatbot_screen.dart';
import '../../../traffic_violations/views/traffic_violations_screen.dart';
import '../../views/admin_security_hub.dart';
import '../../views/manage_users.dart';

/// The admin side menu: profile header, settings, every admin page, logout.
class AdminDrawer extends StatelessWidget {
  const AdminDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.black,
      child: ListView(
        padding: EdgeInsets.zero.withSafeBottom(context),
        children: [
          const _DrawerHeader(),
          const LanguagePicker(dark: true),
          const Divider(color: Colors.white24),
          const BiometricSettingsTile(dark: true),
          ...cascadeIn(from: EnterFrom.start, [
            _DrawerLink(
              Icons.directions_car,
              context.t('manageCars'),
              const ManageCarsScreen(),
            ),
            _DrawerLink(
              Icons.people,
              context.t('users'),
              const ManageUsersScreen(),
            ),
            _DrawerLink(
              Icons.calendar_today,
              context.t('bookings'),
              const ManageBookingsScreen(),
            ),
            _DrawerLink(
              Icons.card_giftcard,
              context.t('complimentary'),
              const ComplimentaryRentalsScreen(),
            ),
            _DrawerLink(
              Icons.badge,
              context.t('chauffeurs'),
              const ManageChauffeursScreen(),
            ),
            _DrawerLink(
              Icons.star,
              context.t('reviews'),
              const ManageReviewsScreen(),
            ),
            _DrawerLink(
              Icons.gavel,
              context.t('trafficViolations'),
              const TrafficViolationsScreen(),
            ),
            _DrawerLink(
              Icons.security,
              tr('securityGps'),
              const AdminSecurityHub(),
            ),
            _DrawerLink(
              Icons.attach_money,
              context.t('payments'),
              const ViewPaymentsScreen(),
            ),
            _DrawerLink(
              Icons.toggle_on,
              tr('paymentMethods'),
              const PaymentSettingsScreen(),
            ),
            _DrawerLink(
              Icons.smart_toy,
              context.t('askAi'),
              const ChatbotScreen(userName: 'Admin', adminMode: true),
            ),
          ]),
          const Divider(color: Colors.white54),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: Text(
              context.t('logout'),
              style: const TextStyle(color: Colors.white),
            ),
            onTap: () => unawaited(_confirmLogout(context)),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.t('confirmLogout')),
        content: Text(context.t('logoutConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(context.t('logout')),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;
    await AuthNavigation.signOut(context);
  }
}

class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.paddingOf(context).top + 16,
        16,
        16,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF1A1A1A),
        border: Border(bottom: BorderSide(color: Colors.orange, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CircleAvatar(
            backgroundColor: Colors.orange,
            radius: 30,
            child: Icon(
              Icons.admin_panel_settings,
              color: Colors.black,
              size: 36,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            context.t('adminPanel'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            tr('systemControlCenter'),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

/// Closes the drawer, then opens [page].
class _DrawerLink extends StatelessWidget {
  const _DrawerLink(this.icon, this.title, this.page);

  final IconData icon;
  final String title;
  final Widget page;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: Colors.orange),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      onTap: () {
        Navigator.pop(context);
        unawaited(openPage<void>(context, page));
      },
    );
  }
}
