import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../fleet/views/cars_screen.dart';
import '../../support/views/contact_screen.dart';
import '../../bookings/views/my_bookings_screen.dart';
import '../../profile/views/profile_screen.dart';
import '../../support/views/chatbot_screen.dart';
import '../../fleet/views/favorites_screen.dart';
import '../../auth/services/auth_navigation.dart';
import '../../notifications/views/notifications_inbox_screen.dart';
import '../../traffic_violations/views/my_traffic_violations_screen.dart';
import '../../auth/views/complete_profile_screen.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/widgets/language_picker.dart';
import '../widgets/user_charts.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/image_decode.dart';
import '../../../core/utils/safe_insets.dart';
import '../../../core/motion/page_transitions.dart';
import '../../../data/auth_repository.dart';
import '../../../data/user_repository.dart';
import '../widgets/customer_dashboard_sections.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _auth = AuthRepository.instance;

  String _userName = tr('guest');
  String? _profileImageUrl;

  @override
  void initState() {
    super.initState();
    unawaited(_loadUserData());
    unawaited(NotificationService.instance.initialize());
  }

  Future<void> _loadUserData() async {
    final user = _auth.currentUser;
    if (user == null) return;
    final DocumentSnapshot<Map<String, dynamic>> doc;
    try {
      doc = await UserRepository.instance.getProfile(user.uid);
    } catch (e) {
      debugPrint('Could not load profile: $e');
      return;
    }
    if (!mounted) return;

    final data = doc.data();
    if (data != null) {
      final role = data['role']?.toString() ?? 'user';
      final completed = data['profile_completed'] == true;

      if (role != 'admin' && !completed) {
        Navigator.pushAndRemoveUntil(
          context,
          fadeThroughRoute((_) => const CompleteProfileScreen()),
          (route) => false,
        );
        return;
      }
    }

    setState(() {
      _userName = data?['name'] ?? user.displayName ?? context.t('guest');
      _profileImageUrl = data?['profile_image_url'] as String?;
    });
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
      MaterialPageRoute(builder: (_) => ChatbotScreen(userName: _userName)),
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
    final user = _auth.currentUser;
    final email = user?.email ?? '';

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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openChatbot,
        backgroundColor: AppTheme.accent,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.smart_toy_outlined),
        label: Text(context.t('askAi')),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WelcomeBanner(name: _userName, email: email),
              const SizedBox(height: 24),
              Text(
                context.t('overview'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              UserStatsSection(
                userId: user?.uid,
                email: email,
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
              UserTrafficTicketsBanner(userId: user?.uid, email: email),
              const SizedBox(height: 24),
              Text(
                context.t('bookings'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              if (user != null) UserAnalyticsSection(userId: user.uid),
              const SizedBox(height: 24),
              Text(
                context.t('recentActivity'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              RecentBookingsSection(userId: user?.uid, email: email),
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
                _userName,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: Colors.white,
                ),
              ),
              accountEmail: Text(
                _auth.currentUser?.email ?? '',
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
                  backgroundImage:
                      _profileImageUrl != null && _profileImageUrl!.isNotEmpty
                      ? ResizeImage(
                          CachedNetworkImageProvider(_profileImageUrl!),
                          // Drawer header avatar is 72 px across.
                          width: decodeWidth(context, 72),
                        )
                      : null,
                  child: _profileImageUrl == null || _profileImageUrl!.isEmpty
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
