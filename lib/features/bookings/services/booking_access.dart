import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/l10n/locale_service.dart';

/// Loads a booking the signed-in customer owns (by uid or email), or
/// throws the same errors every customer action reports.
Future<
  ({
    User user,
    DocumentReference<Map<String, dynamic>> ref,
    Map<String, dynamic> data,
  })
>
loadOwnedBooking(String bookingId) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) throw Exception(tr('notSignedIn'));

  final ref = FirebaseFirestore.instance.collection('bookings').doc(bookingId);
  final doc = await ref.get();
  if (!doc.exists) throw Exception(tr('bookingNotFound'));

  final data = doc.data()!;
  if (data['userId'] != user.uid && data['user_email'] != user.email) {
    throw Exception(tr('notAllowed'));
  }
  return (user: user, ref: ref, data: data);
}

/// Throws unless the signed-in user has the admin role.
Future<void> requireAdmin() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) throw Exception(tr('notSignedIn'));

  final userDoc = await FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .get();
  if (userDoc.data()?['role'] != 'admin') {
    throw Exception(tr('adminRequired'));
  }
}
