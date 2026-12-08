import 'package:flutter/foundation.dart';

import '../../../core/mvvm/view_model.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../../data/auth_repository.dart';
import '../../../data/user_repository.dart';
import '../services/user_profile_service.dart';

/// The pictures on a profile.
enum ProfilePhoto {
  avatar('profile', 'profile_image_url', 'profile_public_id'),
  nationalId('national_id', 'national_id_url', 'national_id_public_id'),
  license('license_id', 'license_id_url', 'license_id_public_id');

  const ProfilePhoto(this.filePrefix, this.urlField, this.idField);
  final String filePrefix;
  final String urlField;
  final String idField;
}

/// What the profile form's text fields start with.
typedef ProfileDetails = ({
  String name,
  String email,
  String phone,
  String nationalId,
});

/// The signed-in user's own profile: details, photo and ID pictures.
class ProfileViewModel extends ViewModel {
  ProfileViewModel({
    String? Function()? uid,
    String? Function()? authEmail,
    Future<Map<String, dynamic>?> Function(String uid)? loadProfile,
    Future<Map<String, dynamic>?> Function(Uint8List bytes, String filename)?
    upload,
    Future<void> Function(String uid, Map<String, dynamic> fields)? update,
  }) : _uid = uid ?? (() => AuthRepository.instance.currentUid),
       _authEmail =
           authEmail ?? (() => AuthRepository.instance.currentUser?.email),
       _loadProfile =
           loadProfile ??
           ((uid) async =>
               (await UserRepository.instance.getProfile(uid)).data()),
       _upload =
           upload ??
           ((bytes, filename) =>
               CloudinaryService().uploadBytes(bytes, filename: filename)),
       _update = update ?? UserProfileService.update;

  final String? Function() _uid;
  final String? Function() _authEmail;
  final Future<Map<String, dynamic>?> Function(String) _loadProfile;
  final Future<Map<String, dynamic>?> Function(Uint8List, String) _upload;
  final Future<void> Function(String, Map<String, dynamic>) _update;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  // Picked pictures are bytes (not dart:io File), so this also works on
  // the web.
  final _picked = <ProfilePhoto, Uint8List>{};
  final _urls = <ProfilePhoto, String>{};

  Uint8List? pickedOf(ProfilePhoto photo) => _picked[photo];
  String? urlOf(ProfilePhoto photo) => _urls[photo];

  void pick(ProfilePhoto photo, Uint8List bytes) {
    _picked[photo] = bytes;
    notifyListeners();
  }

  /// Reads the profile. Null when signed out or it could not be read.
  Future<ProfileDetails?> load() async {
    final uid = _uid();
    Map<String, dynamic>? data;
    if (uid != null) {
      try {
        data = await _loadProfile(uid);
      } catch (e) {
        debugPrint('Could not load profile: $e');
      }
    }
    _isLoading = false;
    if (data != null) {
      for (final photo in ProfilePhoto.values) {
        final url = data[photo.urlField]?.toString();
        if (url != null && url.isNotEmpty) _urls[photo] = url;
      }
    }
    notifyListeners();
    if (data == null) return null;
    return (
      name: data['name']?.toString() ?? '',
      email: data['email']?.toString() ?? _authEmail() ?? '',
      phone: (data['phone'] ?? data['phone_number'])?.toString() ?? '',
      nationalId: data['national_id']?.toString() ?? '',
    );
  }

  /// Uploads newly picked pictures and saves the profile.
  Future<void> save({
    required String name,
    required String phone,
    required String nationalId,
  }) => runBusy(() async {
    final uid = _uid();
    if (uid == null) return;
    final updates = <String, dynamic>{
      'name': name.trim(),
      'phone': phone.trim(),
      'phone_number': phone.trim(),
      'national_id': nationalId.trim(),
    };
    for (final MapEntry(key: photo, value: bytes) in _picked.entries) {
      final uploaded = await _upload(bytes, '${photo.filePrefix}_$uid.jpg');
      if (uploaded == null) continue;
      updates[photo.urlField] = uploaded['secure_url'];
      updates[photo.idField] = uploaded['public_id'];
      final url = uploaded['secure_url']?.toString();
      if (url != null) _urls[photo] = url;
    }
    await _update(uid, updates);
  });
}
