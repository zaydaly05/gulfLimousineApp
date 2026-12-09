import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/widgets/check_for_updates.dart';
import '../../../core/widgets/language_picker.dart';
import '../view_models/admin_dashboard_view_model.dart';
import '../widgets/charts/admin_analytics_section.dart';
import '../widgets/dashboard/admin_drawer.dart';
import '../widgets/dashboard/bookings_overview_section.dart';
import '../widgets/dashboard/complimentary_summary_section.dart';
import '../widgets/dashboard/recent_bookings_list.dart';
import '../widgets/dashboard/traffic_violations_summary_section.dart';

/// The admin home screen. The stat grid, charts and recent bookings share
/// one [AdminDashboardViewModel]; the gifts and tickets panels each follow
/// their own list's view model.
class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final _vm = AdminDashboardViewModel();

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    unawaited(NotificationService.instance.initialize());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        title: Text(
          context.t('adminTitle'),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: const [
          CheckForUpdatesButton(),
          LanguageToggleButton(dark: true, showText: false),
          SizedBox(width: 4),
        ],
        iconTheme: const IconThemeData(color: Colors.orange),
      ),
      drawer: const AdminDrawer(),
      body: RefreshIndicator(
        onRefresh: liveDataRefresh,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            24 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: EntranceCascade(
            children: [
              Text(
                context.t('dashboardOverview'),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              BookingsOverviewSection(vm: _vm),
              const SizedBox(height: 16),
              const ComplimentarySummarySection(),
              const SizedBox(height: 16),
              const TrafficViolationsSummarySection(),
              const SizedBox(height: 25),
              AdminAnalyticsSection(vm: _vm),
              const SizedBox(height: 25),
              RecentBookingsList(vm: _vm),
            ],
          ),
        ),
      ),
    );
  }
}
