import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/mvvm/stream_view_model.dart';
import '../../../core/utils/stream_fallback.dart';
import '../../../data/auth_repository.dart';
import '../../../data/user_repository.dart';
import '../models/inbox_item.dart';

/// The signed-in user's inbox: the newest [pageSize] notifications.
class NotificationsViewModel extends StreamViewModel<List<InboxItem>> {
  /// [uid] defaults to the signed-in user.
  NotificationsViewModel({String? uid, UserRepository? repository})
    : this._(
        uid ?? AuthRepository.instance.currentUid,
        repository ?? UserRepository.instance,
      );

  NotificationsViewModel._(this._uid, this._repository)
    : super(switch (_uid) {
        null => Stream.value(const []),
        final uid => withFallbackOnError(
          _repository.watchNotifications(uid, limit: pageSize),
          () => _repository.watchNotificationsUnordered(uid, limit: pageSize),
        ).map((s) => [for (final d in s.docs) InboxItem(d.id, d.data())]),
      });

  static const pageSize = 50;

  final String? _uid;
  final UserRepository _repository;

  bool get isSignedIn => _uid != null;

  List<InboxItem> get items => value ?? const [];

  /// Marks a notification read. Best effort: a failure only means it stays
  /// bold, so it is logged, not shown.
  Future<void> markRead(String id) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await _repository.markNotificationRead(uid, id);
    } catch (e) {
      debugPrint('Could not mark notification read: $e');
    }
  }
}
