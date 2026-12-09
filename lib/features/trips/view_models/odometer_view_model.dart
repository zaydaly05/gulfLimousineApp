import 'package:flutter/foundation.dart';

import '../../../core/errors/friendly_error.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/mvvm/view_model.dart';
import '../../../core/services/cloudinary_service.dart';
import '../services/km_billing_service.dart';
import '../services/odometer_service.dart';
import '../services/rental_inspection_service.dart';

typedef RecordKm = Future<void> Function({
  required String bookingId,
  required int km,
  required String photoUrl,
  required String photoPublicId,
  required bool isStart,
});

/// The odometer reading at pickup or return, with a photo as proof. On
/// return it also previews the charge for km over the allowance.
class OdometerViewModel extends ViewModel {
  OdometerViewModel(
    this.bookingId,
    this.booking, {
    required this.isStart,
    Future<int?> Function(Uint8List photo)? readKm,
    Future<Map<String, dynamic>?> Function(Uint8List bytes, String filename)?
    upload,
    RecordKm? record,
  }) : _readKm = readKm ?? OdometerService.extractKmFromImage,
       _upload =
           upload ??
           ((bytes, filename) =>
               CloudinaryService().uploadBytes(bytes, filename: filename)),
       _record = record ?? _recordWithService;

  static Future<void> _recordWithService({
    required String bookingId,
    required int km,
    required String photoUrl,
    required String photoPublicId,
    required bool isStart,
  }) => isStart
      ? RentalInspectionService.recordStartKm(
          bookingId: bookingId,
          km: km,
          photoUrl: photoUrl,
          photoPublicId: photoPublicId,
        )
      : RentalInspectionService.recordEndKmAndFinalize(
          bookingId: bookingId,
          km: km,
          photoUrl: photoUrl,
          photoPublicId: photoPublicId,
        );

  final String bookingId;
  final Map<String, dynamic> booking;
  final bool isStart;
  final Future<int?> Function(Uint8List) _readKm;
  final Future<Map<String, dynamic>?> Function(Uint8List, String) _upload;
  final RecordKm _record;

  int get rentalDays {
    final days = booking['days'];
    return days is num ? days.toInt().clamp(1, 3650) : 1;
  }

  /// The reading recorded at pickup, when there is one.
  int? get startKm {
    final odometer = booking['odometer'];
    if (odometer is Map && odometer['startKm'] is num) {
      return (odometer['startKm'] as num).toInt();
    }
    return null;
  }

  // Bytes rather than dart:io File, so this also works on the web.
  Uint8List? _photo;
  Uint8List? get photo => _photo;
  ({String url, String publicId})? _uploaded;

  bool _isReadingPhoto = false;
  bool get isReadingPhoto => _isReadingPhoto;

  String? _error;
  String? get error => _error;
  set error(String? message) {
    _error = message;
    notifyListeners();
  }

  /// Keeps [bytes] as the photo and returns the km read from it, if any.
  Future<int?> setPhoto(Uint8List bytes) async {
    _photo = bytes;
    _uploaded = null;
    _error = null;
    _isReadingPhoto = true;
    notifyListeners();
    try {
      return await _readKm(bytes);
    } finally {
      _isReadingPhoto = false;
      notifyListeners();
    }
  }

  static int? parseKm(String text) =>
      int.tryParse(text.trim().replaceAll(',', ''));

  /// The extra-km charge if [kmText] were the return reading; null at
  /// pickup or when it can't be worked out yet.
  ({KmBillingResult billing, double base, double finalAmount})? billingFor(
    String kmText,
  ) {
    final start = startKm;
    final end = parseKm(kmText);
    if (isStart || start == null || end == null || end < start) return null;
    final billing = KmBillingService.calculate(
      startKm: start,
      endKm: end,
      rentalDays: rentalDays,
    );
    final base = (booking['total_amount'] as num?)?.toDouble() ?? 0;
    return (
      billing: billing,
      base: base,
      finalAmount: KmBillingService.finalAmount(
        baseAmount: base,
        billing: billing,
      ),
    );
  }

  /// Uploads the photo (once) and records [kmText]. True when done;
  /// otherwise [error] says why.
  Future<bool> submit(String kmText) async {
    final km = parseKm(kmText);
    if (km == null || km <= 0) {
      error = tr('enterValidOdometer');
      return false;
    }
    final photo = _photo;
    if (photo == null) {
      error = tr('photoOdometerFirst');
      return false;
    }
    final start = startKm;
    if (!isStart && start != null && km < start) {
      error = tr('returnReadingMin', args: {'km': '$start'});
      return false;
    }
    _error = null;
    final done = await runBusy(() async {
      try {
        final uploaded = _uploaded ?? await _uploadPhoto(photo);
        await _record(
          bookingId: bookingId,
          km: km,
          photoUrl: uploaded.url,
          photoPublicId: uploaded.publicId,
          isStart: isStart,
        );
        return true;
      } catch (e) {
        _error = friendlyError(e);
        return false;
      }
    });
    return done ?? false;
  }

  Future<({String url, String publicId})> _uploadPhoto(Uint8List photo) async {
    final upload = await _upload(photo, 'odometer_$bookingId.jpg');
    if (upload == null) throw Exception(tr('failedUploadPhoto'));
    return _uploaded = (
      url: upload['secure_url']?.toString() ?? '',
      publicId: upload['public_id']?.toString() ?? '',
    );
  }
}
