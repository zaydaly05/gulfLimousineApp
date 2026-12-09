import 'package:cloud_firestore/cloud_firestore.dart';

import 'collections.dart';
import 'firestore_repository.dart';

/// User profiles and each user's notification inbox.
class UserRepository extends FirestoreRepository {
  UserRepository([super.db]);

  /// The app-wide repository; tests may replace it.
  static UserRepository instance = UserRepository();

  QueryStream watchAll() => db.collection(Collections.users).snapshots();

  Future<DocumentSnapshot<Json>> getProfile(String uid) =>
      db.collection(Collections.users).doc(uid).get();

  /// A user's notifications, newest first.
  QueryStream watchNotifications(String uid, {required int limit}) =>
      inbox(uid)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .snapshots();

  /// Same notifications without ordering: a fallback for when the ordered
  /// query fails (e.g. some documents lack createdAt).
  QueryStream watchNotificationsUnordered(String uid, {required int limit}) =>
      inbox(uid).limit(limit).snapshots();

  Future<void> markNotificationRead(String uid, String id) =>
      inbox(uid).doc(id).update({'read': true});

  CollectionReference<Json> inbox(String uid) => db
      .collection(Collections.users)
      .doc(uid)
      .collection(Collections.notifications);
}
