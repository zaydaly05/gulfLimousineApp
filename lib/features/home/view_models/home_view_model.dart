import 'package:flutter/foundation.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/mvvm/view_model.dart';
import '../../../data/auth_repository.dart';
import '../../../data/user_repository.dart';

typedef SignedInUser = ({String uid, String? email, String? displayName});

/// The customer home: who is signed in, and whether they must finish
/// their profile first.
class HomeViewModel extends ViewModel {
  HomeViewModel({
    SignedInUser? Function()? user,
    Future<Map<String, dynamic>?> Function(String uid)? loadProfile,
  }) : _user = user ?? _currentUser,
       _loadProfile =
           loadProfile ??
           ((uid) async =>
               (await UserRepository.instance.getProfile(uid)).data());

  static SignedInUser? _currentUser() {
    final user = AuthRepository.instance.currentUser;
    if (user == null) return null;
    return (uid: user.uid, email: user.email, displayName: user.displayName);
  }

  final SignedInUser? Function() _user;
  final Future<Map<String, dynamic>?> Function(String) _loadProfile;

  String? _name;
  String get name => _name ?? tr('guest');

  String? get uid => _user()?.uid;
  String get email => _user()?.email ?? '';

  String? _photoUrl;
  String? get photoUrl => _photoUrl;

  /// Reads the profile. True when a customer has not finished it yet and
  /// must do that before using the app.
  Future<bool> load() async {
    final user = _user();
    if (user == null) return false;
    final Map<String, dynamic>? data;
    try {
      data = await _loadProfile(user.uid);
    } catch (e) {
      debugPrint('Could not load profile: $e');
      return false;
    }
    if (data != null) {
      final role = data['role']?.toString() ?? 'user';
      if (role != 'admin' && data['profile_completed'] != true) return true;
    }
    _name = data?['name']?.toString() ?? user.displayName;
    final url = data?['profile_image_url']?.toString();
    _photoUrl = url == null || url.isEmpty ? null : url;
    notifyListeners();
    return false;
  }
}
