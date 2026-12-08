import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/mvvm/view_model_builder.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/skeleton_list.dart';
import '../view_models/notifications_view_model.dart';

/// The signed-in user's notifications; tapping one marks it read.
class NotificationsInboxScreen extends StatelessWidget {
  const NotificationsInboxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<NotificationsViewModel>(
      create: NotificationsViewModel.new,
      builder: (context, vm) {
        if (!vm.isSignedIn) {
          return Scaffold(
            body: Center(child: Text(context.t('signInTickets'))),
          );
        }
        return Scaffold(
          appBar: AppBar(title: Text(context.t('notificationsTitle'))),
          body: RefreshIndicator(
            onRefresh: liveDataRefresh,
            child: Builder(
              builder: (context) {
                if (vm.isLoading) return const SkeletonList(itemHeight: 64);
                if (vm.items.isEmpty) {
                  return EmptyState(
                    icon: Icons.notifications_none,
                    message: context.t('noNotifications'),
                  );
                }
                return _InboxList(vm: vm);
              },
            ),
          ),
        );
      },
    );
  }
}

class _InboxList extends StatelessWidget {
  const _InboxList({required this.vm});

  final NotificationsViewModel vm;

  @override
  Widget build(BuildContext context) {
    final items = vm.items;
    return ListCascade(
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final item = items[index];
          return FadeSlideIn(
            key: ValueKey(item.id),
            index: index,
            child: ListTile(
              leading: Icon(
                Icons.notifications,
                color: item.read ? Colors.grey : AppTheme.accent,
              ),
              title: Text(
                item.title,
                style: TextStyle(
                  fontWeight: item.read ? FontWeight.normal : FontWeight.bold,
                ),
              ),
              subtitle: Text(item.body),
              onTap: () => unawaited(vm.markRead(item.id)),
            ),
          );
        },
      ),
    );
  }
}
