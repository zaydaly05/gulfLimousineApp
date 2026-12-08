import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/mvvm/view_model.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../../data/car_repository.dart';
import '../../../data/models/fleet.dart';

/// Admin: add a car, or edit one when [carId] is given.
class CarFormViewModel extends ViewModel {
  CarFormViewModel({
    this.carId,
    Map<String, dynamic>? initial,
    CarRepository? repository,
    Future<Map<String, dynamic>?> Function()? pickAndUpload,
    Future<void> Function(String publicId)? deleteAsset,
  }) : _repository = repository ?? CarRepository.instance,
       _pickAndUpload = pickAndUpload ?? CloudinaryService().uploadImage,
       _deleteAsset = deleteAsset ?? CloudinaryService().deleteAsset,
       _imageUrl = initial?['image_url']?.toString(),
       _publicId = initial?['public_id']?.toString(),
       _originalPublicId = initial?['public_id']?.toString(),
       colors = initial == null ? const [] : Fleet.colorsOf(initial);

  final String? carId;
  final CarRepository _repository;
  final Future<Map<String, dynamic>?> Function() _pickAndUpload;
  final Future<void> Function(String) _deleteAsset;
  final String? _originalPublicId;

  bool get isEditing => carId != null;

  /// Set by the colours editor; it redraws itself, so no notify.
  List<FleetColor> colors;

  String fuelType = 'Petrol';
  void setFuelType(String value) {
    fuelType = value;
    notifyListeners();
  }

  String? _imageUrl;
  String? _publicId;
  String? get imageUrl => _imageUrl;
  String? get publicId => _publicId;

  /// What stops the car being saved, as a message, or null.
  String? problem() {
    final colorProblem = Fleet.validate(colors);
    if (colorProblem != null) return colorProblem;
    if (colors.isEmpty) return tr('addOneColour');
    if (!isEditing && _imageUrl == null) return tr('pleaseUploadACarImage');
    return null;
  }

  /// Picks and uploads a photo. True when one was uploaded; null if busy.
  /// When editing, the old photo is only deleted once the car is saved,
  /// so cancelling never leaves the car without one.
  Future<bool?> uploadImage() => runBusy(() async {
    final data = await _pickAndUpload();
    if (data == null) return false;
    _imageUrl = data['secure_url']?.toString();
    _publicId = data['public_id']?.toString();
    return true;
  });

  /// Adds or updates the car. [seats] is only used when adding.
  Future<void> save({
    required String name,
    required String nameAr,
    required String brand,
    required double price,
    int? seats,
  }) => runBusy(() async {
    final fields = {
      'name': name.trim(),
      'brand': brand.trim(),
      'price_per_day': price,
      'colors': [for (final c in colors) c.toMap()],
      'image_url': _imageUrl,
      'public_id': _publicId,
    };
    final id = carId;
    if (id == null) {
      await _repository.add({
        ...fields,
        if (nameAr.trim().isNotEmpty) 'name_ar': nameAr.trim(),
        'seats': ?seats,
        'fuel_type': fuelType,
        'available': true,
        'created_at': FieldValue.serverTimestamp(),
      });
    } else {
      await _repository.update(id, {...fields, 'name_ar': nameAr.trim()});
      await _deleteReplacedImage();
    }
  });

  /// Best effort: the car already points at the new photo.
  Future<void> _deleteReplacedImage() async {
    final oldId = _originalPublicId;
    if (oldId == null || oldId.isEmpty || oldId == _publicId) return;
    try {
      await _deleteAsset(oldId);
    } catch (e) {
      debugPrint('Old car image delete failed: $e');
    }
  }
}
