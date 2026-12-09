import 'package:flutter/foundation.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/mvvm/view_model.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../../data/auth_repository.dart';
import '../../profile/services/user_profile_service.dart';

typedef Upload = Map<String, dynamic>;

typedef SaveProfile = Future<void> Function(
  String uid, {
  required String nationalId,
  required String phone,
  required Upload nationalIdUpload,
  required Upload licenseIdUpload,
});

/// The ID pictures and details a new user adds before using the app.
class CompleteProfileViewModel extends ViewModel {
  CompleteProfileViewModel({
    String? Function()? uid,
    Future<Upload?> Function(Uint8List bytes, String filename)? upload,
    SaveProfile? save,
  }) : _uid = uid ?? (() => AuthRepository.instance.currentUid),
       _upload =
           upload ??
           ((bytes, filename) =>
               CloudinaryService().uploadBytes(bytes, filename: filename)),
       _save = save ?? UserProfileService.completeProfile;

  final String? Function() _uid;
  final Future<Upload?> Function(Uint8List, String) _upload;
  final SaveProfile _save;

  // Bytes rather than dart:io File, so this also works on the web.
  Uint8List? _nationalIdImage;
  Uint8List? _licenseIdImage;
  Uint8List? get nationalIdImage => _nationalIdImage;
  Uint8List? get licenseIdImage => _licenseIdImage;
  bool get hasBothImages => _nationalIdImage != null && _licenseIdImage != null;

  void setImage({required bool nationalId, required Uint8List bytes}) {
    if (nationalId) {
      _nationalIdImage = bytes;
    } else {
      _licenseIdImage = bytes;
    }
    notifyListeners();
  }

  /// Uploads both pictures and saves the profile. Call once
  /// [hasBothImages] is true.
  Future<void> submit({required String nationalId, required String phone}) =>
      runBusy(() async {
        final uid = _uid();
        if (uid == null) throw Exception(tr('notSignedIn'));
        final idUpload = await _upload(
          _nationalIdImage!,
          'national_id_$uid.jpg',
        );
        final licenseUpload = await _upload(
          _licenseIdImage!,
          'license_id_$uid.jpg',
        );
        if (idUpload == null || licenseUpload == null) {
          throw Exception(tr('failedUploadImages'));
        }
        await _save(
          uid,
          nationalId: nationalId.trim(),
          phone: phone.trim(),
          nationalIdUpload: idUpload,
          licenseIdUpload: licenseUpload,
        );
      });
}
