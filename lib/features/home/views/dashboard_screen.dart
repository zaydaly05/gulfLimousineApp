import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/motion/page_transitions.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/image_decode.dart';
import '../../../core/utils/safe_insets.dart';
import '../../../core/widgets/language_picker.dart';
import '../../../core/widgets/section_title.dart';
import '../../auth/services/auth_navigation.dart';
import '../../auth/views/complete_profile_screen.dart';
import '../../bookings/views/my_bookings_screen.dart';
import '../../fleet/views/cars_screen.dart';
import '../../fleet/views/favorites_screen.dart';
import '../../notes/views/trip_notes_screen.dart';
import '../../notifications/views/notifications_inbox_screen.dart';
import '../../profile/views/profile_screen.dart';
import '../../support/views/chatbot_screen.dart';
import '../../support/views/contact_screen.dart';
import '../../traffic_violations/views/my_traffic_violations_screen.dart';
import '../view_models/customer_dashboard_view_model.dart';
import '../view_models/home_view_model.dart';
import '../widgets/customer_dashboard_sections.dart';
import '../widgets/user_charts.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _vm = HomeViewModel();

  /// Stat cards, charts and recent bookings. Follows the account signed in
  /// when the screen opened; signing out leaves this screen.
  late final _live = CustomerDashboardViewModel(
    userId: _vm.uid,
    email: _vm.email,
  );

  @override
  void initState() {
    super.initState();
    unawaited(_loadUserData());
    unawaited(NotificationService.instance.initialize());
  }

  @override
  void dispose() {
    _vm.dispose();
    _live.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    final mustCompleteProfile = await _vm.load();
    if (!mustCompleteProfile || !mounted) return;
    unawaited(
      Navigator.pushAndRemoveUntil(
        context,
        fadeThroughRoute((_) => const CompleteProfileScreen()),
        (route) => false,
      ),
    );
  }

  Future<void> _openProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
    await _loadUserData();
  }

  Future<void> _openChatbot() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChatbotScreen(userName: _vm.name)),
    );
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.t('logout')),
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
    if (confirm != true || !mounted) return;
    await AuthNavigation.signOut(context);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => _page(context),
    );
  }

  Widget _page(BuildContext context) {
    final email = _vm.email;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('appName')),
        actions: [
          // AppBar is black, so use the light-on-dark variant.
          const LanguageToggleButton(dark: true, showText: false),
          IconButton(
            tooltip: context.t('notifications'),
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const NotificationsInboxScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: context.t('profile'),
            icon: const Icon(Icons.person_outline),
            onPressed: _openProfile,
          ),
        ],
      ),
      drawer: _buildDrawer(context),
      floatingActionButton: PulseHalo(
        color: AppTheme.accent,
        radius: 16,
        delay: const Duration(seconds: 2),
        child: FloatingActionButton.extended(
          onPressed: _openChatbot,
          backgroundColor: AppTheme.accent,
          foregroundColor: Colors.black,
          icon: const Icon(Icons.smart_toy_outlined),
          label: Text(context.t('askAi')),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadUserData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            88 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: EntranceCascade(
            children: [
              WelcomeBanner(name: _vm.name, email: email),
              const SizedBox(height: 24),
              SectionTitle(context.t('overview')),
              const SizedBox(height: 12),
              UserStatsSection(
                vm: _live,
                onCarsTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CarsScreen()),
                ),
                onBookingsTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MyBookingsScreen()),
                ),
              ),
              // Brings its own top gap, so a hidden banner leaves none.
              const UserTrafficTicketsBanner(),
              const SizedBox(height: 24),
              SectionTitle(context.t('bookings')),
              const SizedBox(height: 12),
              if (_vm.uid != null) UserAnalyticsSection(vm: _live),
              const SizedBox(height: 24),
              SectionTitle(context.t('recentActivity')),
              const SizedBox(height: 12),
              RecentBookingsSection(vm: _live),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      child: ListView(
        padding: EdgeInsets.zero.withSafeBottom(context),
        children: [
          // UserAccountsDrawerHeader already clears the status bar.
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF000000), Color(0xFF1A1A1A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: UserAccountsDrawerHeader(
              margin: EdgeInsets.zero,
              accountName: Text(
                _vm.name,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: Colors.white,
                ),
              ),
              accountEmail: Text(
                _vm.email,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 14,
                ),
              ),
              currentAccountPicture: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.accent, width: 2),
                ),
                child: CircleAvatar(
                  backgroundColor: const Color(0xFF333333),
                  backgroundImage: _vm.photoUrl != null
                      ? ResizeImage(
                          CachedNetworkImageProvider(_vm.photoUrl!),
                          // Drawer header avatar is 72 px across.
                          width: decodeWidth(context, 72),
                        )
                      : null,
                  child: _vm.photoUrl == null
                      ? const Icon(Icons.person, color: Colors.white, size: 36)
                      : null,
                ),
              ),
              decoration: const BoxDecoration(color: Colors.transparent),
            ),
          ),
          const SizedBox(height: 8),
          const LanguagePicker(dark: false),
          const Divider(),
          ...cascadeIn(from: EnterFrom.start, [
            _drawerTile(
              Icons.home,
              context.t('home'),
              () => Navigator.pop(context),
            ),
            _drawerNavTile(
              Icons.directions_car,
              context.t('browseCars'),
              const CarsScreen(),
            ),
            _drawerNavTile(
              Icons.calendar_today,
              context.t('myBookings'),
              const MyBookingsScreen(),
            ),
            _drawerNavTile(
              Icons.gavel,
              context.t('trafficTickets'),
              const MyTrafficViolationsScreen(),
            ),
            _drawerNavTile(
              Icons.favorite,
              context.t('favorites'),
              const FavoritesScreen(),
            ),
            _drawerNavTile(
              Icons.sticky_note_2_outlined,
              context.t('tripNotes'),
              const TripNotesScreen(),
            ),
            _drawerNavTile(
              Icons.notifications_outlined,
              context.t('notifications'),
              const NotificationsInboxScreen(),
            ),
            _drawerTile(Icons.person, context.t('profile'), () {
              Navigator.pop(context);
              unawaited(_openProfile());
            }),
            _drawerNavTile(
              Icons.phone,
              context.t('contact'),
              const ContactScreen(),
            ),
            _drawerTile(Icons.smart_toy_outlined, context.t('aiAssistant'), () {
              Navigator.pop(context);
              unawaited(_openChatbot());
            }),
          ]),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: Text(context.t('logout')),
            onTap: () {
              Navigator.pop(context);
              unawaited(_logout());
            },
          ),
        ],
      ),
    );
  }

  /// Drawer entry that closes the drawer and opens [page].
  ListTile _drawerNavTile(IconData icon, String title, Widget page) {
    return _drawerTile(icon, title, () {
      Navigator.pop(context);
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    });
  }

  ListTile _drawerTile(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.accent),
      title: Text(title),
      onTap: onTap,
    );
  }
}
