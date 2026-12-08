import 'dart:io';

import '../../../core/errors/friendly_error.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/mvvm/view_model.dart';
import '../../../core/services/cloudinary_service.dart';
import '../services/rental_inspection_service.dart';

typedef RecordConditionVideo = Future<void> Function({
  required String bookingId,
  required String videoUrl,
  required String videoPublicId,
  required bool isPickup,
});

/// The walk-around video of the car at pickup or return.
class ConditionVideoViewModel extends ViewModel {
  ConditionVideoViewModel(
    this.bookingId, {
    required this.isPickup,
    Future<Map<String, dynamic>?> Function(File video)? upload,
    RecordConditionVideo? record,
  }) : _upload = upload ?? CloudinaryService().uploadVideo,
       _record = record ?? RentalInspectionService.recordConditionVideo;

  final String bookingId;
  final bool isPickup;
  final Future<Map<String, dynamic>?> Function(File) _upload;
  final RecordConditionVideo _record;

  File? _video;
  File? get video => _video;
  set video(File? file) {
    _video = file;
    _error = null;
    notifyListeners();
  }

  String? _error;
  String? get error => _error;
  set error(String? message) {
    _error = message;
    notifyListeners();
  }

  /// Uploads the video and records it. True when done; otherwise [error]
  /// says why.
  Future<bool> submit() async {
    final file = _video;
    if (file == null) {
      error = tr('recordVideoFirst');
      return false;
    }
    _error = null;
    final done = await runBusy(() async {
      try {
        final upload = await _upload(file);
        if (upload == null) throw Exception(tr('failedUploadVideo'));
        await _record(
          bookingId: bookingId,
          videoUrl: upload['secure_url']?.toString() ?? '',
          videoPublicId: upload['public_id']?.toString() ?? '',
          isPickup: isPickup,
        );
        return true;
      } catch (e) {
        _error = friendlyError(e);
        return false;
      }
    });
    return done ?? false;
  }
}
