import 'package:flutter/foundation.dart';

import '../../../core/mvvm/stream_view_model.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../../data/car_repository.dart';
import '../models/car.dart';

/// Admin: the fleet, with photo upload and delete.
class ManageCarsViewModel extends StreamViewModel<List<Car>> {
  ManageCarsViewModel({
    CarRepository? repository,
    Future<Map<String, dynamic>?> Function()? pickAndUpload,
    Future<void> Function(String publicId)? deleteAsset,
  }) : this._(
         repository ?? CarRepository.instance,
         pickAndUpload ?? CloudinaryService().uploadImage,
         deleteAsset ?? CloudinaryService().deleteAsset,
       );

  ManageCarsViewModel._(
    this._repository,
    this._pickAndUpload,
    this._deleteAsset,
  ) : super(
        _repository.watchAll().map(
          (s) => [for (final d in s.docs) Car(d.id, d.data())],
        ),
      );

  final CarRepository _repository;
  final Future<Map<String, dynamic>?> Function() _pickAndUpload;
  final Future<void> Function(String publicId) _deleteAsset;

  List<Car> get cars => value ?? const [];

  /// Deletes [car], then its photo. The car goes first so it never points
  /// at a deleted image. Returns true when the car is gone but its photo
  /// could not be removed.
  Future<bool> deleteCar(Car car) async {
    await _repository.delete(car.id);
    final publicId = car.publicId;
    if (publicId == null || publicId.isEmpty) return false;
    try {
      await _deleteAsset(publicId);
      return false;
    } catch (e) {
      debugPrint('Car image delete failed: $e');
      return true;
    }
  }

  /// Lets the admin pick a photo for [carId] and saves it. False when they
  /// cancelled the picker.
  Future<bool> uploadImage(String carId) async {
    final uploaded = await runBusy(() async {
      final image = await _pickAndUpload();
      if (image == null) return false;
      await _repository.update(carId, {
        'image_url': image['secure_url'],
        'public_id': image['public_id'],
      });
      return true;
    });
    return uploaded ?? false;
  }
}
