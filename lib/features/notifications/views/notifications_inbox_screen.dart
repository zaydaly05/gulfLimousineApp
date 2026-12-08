import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/l10n/notification_text.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/skeleton_list.dart';
import '../../../data/auth_repository.dart';
import '../../../data/user_repository.dart';

class NotificationsInboxScreen extends StatefulWidget {
  const NotificationsInboxScreen({super.key});

  @override
  State<NotificationsInboxScreen> createState() =>
      _NotificationsInboxScreenState();
}

class _NotificationsInboxScreenState extends State<NotificationsInboxScreen> {
  // Streams are created once (late = on first use), not in build():
  // a rebuild (e.g. language change) would otherwise reopen the
  // Firestore listener and flash the loading spinner.
  final _uid = AuthRepository.instance.currentUid;
  late final _notificationsStream = UserRepository.instance.watchNotifications(
    _uid!,
    limit: _pageSize,
  );
  // Unordered fallback, used only if the ordered query fails.
  late final _unorderedNotificationsStream = UserRepository.instance
      .watchNotificationsUnordered(_uid!, limit: _pageSize);
  static const _pageSize = 50;

  @override
  Widget build(BuildContext context) {
    if (_uid == null) {
      return Scaffold(body: Center(child: Text(context.t('signInTickets'))));
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.t('notificationsTitle'))),
      body: RefreshIndicator(
        onRefresh: liveDataRefresh,
        child: StreamBuilder<QuerySnapshot>(
          stream: _notificationsStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SkeletonList(itemHeight: 64);
            }
            if (snapshot.hasError) {
              return StreamBuilder<QuerySnapshot>(
                stream: _unorderedNotificationsStream,
                builder: (context, snap2) {
                  final docs = snap2.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return _empty(context);
                  }
                  return _list(docs);
                },
              );
            }
            final docs = snapshot.data?.docs ?? [];
            if (docs.isEmpty) {
              return _empty(context);
            }
            return _list(docs);
          },
        ),
      ),
    );
  }

  Widget _empty(BuildContext context) {
    return EmptyState(
      icon: Icons.notifications_none,
      message: context.t('noNotifications'),
    );
  }

  Widget _list(List<QueryDocumentSnapshot> docs) {
    return ListCascade(
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: docs.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final doc = docs[index];
          final data = doc.data() as Map<String, dynamic>;
          final read = data['read'] == true;
          final (title, body) = notificationText(data);
          return FadeSlideIn(
            key: ValueKey(doc.id),
            index: index,
            child: ListTile(
              leading: Icon(
                Icons.notifications,
                color: read ? Colors.grey : AppTheme.accent,
              ),
              title: Text(
                title,
                style: TextStyle(
                  fontWeight: read ? FontWeight.normal : FontWeight.bold,
                ),
              ),
              subtitle: Text(body),
              onTap: () {
                unawaited(
                  doc.reference.update({'read': true}).catchError((Object e) {
                    debugPrint('Could not mark notification read: $e');
                  }),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
