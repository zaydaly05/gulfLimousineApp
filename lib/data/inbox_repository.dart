import 'package:cloud_firestore/cloud_firestore.dart';

import 'collections.dart';
import 'firestore_repository.dart';

/// Writes in-app notifications: into one user's inbox, or into the shared
/// admin alerts feed (users cannot write into other users' documents).
class InboxRepository extends FirestoreRepository {
  InboxRepository([super.db]);

  static InboxRepository instance = InboxRepository();

  Future<void> notifyUser({
    required String userId,
    required String title,
    required String body,
    required String type,
    String? bookingId,
    Map<String, Object>? i18n,
  }) async {
    await db
        .collection(Collections.users)
        .doc(userId)
        .collection(Collections.notifications)
        .add({
          'title': title,
          'body': body,
          'i18n': ?i18n,
          'type': type,
          'bookingId': ?bookingId,
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
  }

  Future<void> notifyAdmins({
    required String title,
    required String body,
    required String type,
    String? bookingId,
  }) async {
    await db.collection(Collections.adminAlerts).add({
      'title': title,
      'body': body,
      'type': type,
      'bookingId': ?bookingId,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
