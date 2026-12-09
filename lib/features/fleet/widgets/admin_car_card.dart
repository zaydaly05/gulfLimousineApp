import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/utils/navigation.dart';
import '../../../core/widgets/network_photo.dart';
import '../models/car.dart';
import '../views/edit_car_screen.dart';

/// One car in the admin fleet list, with photo, edit and delete actions.
class AdminCarCard extends StatelessWidget {
  const AdminCarCard({
    super.key,
    required this.car,
    required this.onUploadImage,
    required this.onDelete,
  });

  final Car car;
  final VoidCallback onUploadImage;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final imageUrl = car.imageUrl;
    return Card(
      color: Colors.grey.shade900,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 60,
              height: 60,
              child: imageUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: NetworkPhoto(
                        url: imageUrl,
                        width: 60,
                        fallback: const Icon(
                          Icons.broken_image,
                          color: Colors.red,
                        ),
                      ),
                    )
                  : const Icon(
                      Icons.directions_car,
                      color: Colors.orange,
                      size: 40,
                    ),
            ),
            const SizedBox(width: 12),
            // The name gets the card's full width; the actions sit beside
            // the brand and price below it.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    car.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          [
                            car.brand,
                            tr(
                              'egpPerDay',
                              args: {'amount': '${car.pricePerDay ?? ''}'},
                            ),
                            car.fleetSummary,
                          ].where((l) => l.isNotEmpty).join('\n'),
                          style: TextStyle(
                            color: Colors.grey.shade400,
                            height: 1.4,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.image, color: Colors.orange),
                        tooltip: tr('uploadImage'),
                        onPressed: onUploadImage,
                      ),
                      IconButton(
                        tooltip: context.t('edit'),
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => openPage(
                          context,
                          EditCarScreen(carId: car.id, carData: car.data),
                        ),
                      ),
                      IconButton(
                        tooltip: context.t('delete'),
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: onDelete,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
