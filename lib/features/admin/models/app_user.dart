import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/l10n/locale_service.dart';

/// A user profile as the admin sees it, with the fallbacks for profiles
/// written by older app versions.
class AppUser {
  const AppUser(this.id, this.data);

  final String id;
  final Map<String, dynamic> data;

  String get name {
    final name = data['name']?.toString().trim();
    if (name != null && name.isNotEmpty) return name;
    final email = data['email']?.toString();
    if (email != null && email.contains('@')) return email.split('@').first;
    return tr('noName');
  }

  String get email => data['email']?.toString() ?? '';
  String get phone =>
      data['phone_number']?.toString() ?? data['phone']?.toString() ?? '';
  String get role => data['role']?.toString() ?? '';

  /// Google sign-ups used to write `createdAt`, email sign-ups `created_at`.
  bool get isGoogle =>
      data['auth_provider'] == 'google' ||
      (data['createdAt'] != null && data['created_at'] == null);

  DateTime? get createdAt {
    final value = data['created_at'] ?? data['createdAt'];
    return value is Timestamp ? value.toDate() : null;
  }
}
