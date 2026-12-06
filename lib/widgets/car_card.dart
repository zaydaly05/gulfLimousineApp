import 'dart:async';

import 'package:animations/animations.dart';
import 'package:flutter/material.dart';

import '../l10n/locale_service.dart';
import '../motion/motion.dart';
import '../screens/booking_page.dart';
import '../theme/app_theme.dart';
import 'car_photo.dart';

/// A car in the fleet list: photo, favourite toggle, details and Rent.
class CarCard extends StatelessWidget {
  final Map<String, dynamic> car;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final VoidCallback onRent;

  const CarCard({
    super.key,
    required this.car,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onRent,
  });

  /// The Rent button.
  static const rentKey = ValueKey('car-card-rent');

  @override
  Widget build(BuildContext context) {
    final avg = (car['avgRating'] as num?)?.toDouble();
    final count = (car['reviewCount'] as num?)?.toInt() ?? 0;

    return Column(
      children: [
        Stack(
          children: [
            CarPhoto(imageUrl: car['imageUrl']?.toString()),
            PositionedDirectional(
              top: 8,
              end: 8,
              child: Material(
                color: Colors.white,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: context.t('favorites'),
                  // Exposes the on/off state to screen readers; the
                  // filled vs outlined heart is the visual channel.
                  isSelected: isFavorite,
                  selectedIcon: const Icon(Icons.favorite, color: Colors.red),
                  icon: const Icon(Icons.favorite_border, color: Colors.red),
                  onPressed: onToggleFavorite,
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      car['name'] as String,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${car['brand']} · ${fuelLabel('${car['fuel_type']}')} · ${car['seats'] ?? '-'} ${context.t('seats')}',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                    if (avg != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        '★ ${avg.toStringAsFixed(1)} ($count)',
                        style: const TextStyle(
                          color: AppTheme.accent,
                          fontSize: 13,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      car['price'] as String,
                      style: const TextStyle(
                        color: AppTheme.accent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                key: rentKey,
                onPressed: onRent,
                child: Text(context.t('rent')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A [CarCard] whose Rent button expands the whole card into the
/// [BookingPage]; Back collapses it into the card again.
class RentableCarCard extends StatelessWidget {
  final Map<String, dynamic> car;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;

  const RentableCarCard({
    super.key,
    required this.car,
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    final reduce = reduceMotion(context);
    return OpenContainer<void>(
      tappable: false,
      // The package uses one duration for opening and closing.
      transitionDuration: reduce ? MotionTokens.short : MotionTokens.long,
      transitionType: reduce
          ? ContainerTransitionType.fadeThrough
          : ContainerTransitionType.fade,
      closedElevation: 4,
      closedShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      closedColor: Colors.white,
      openColor: AppTheme.background,
      closedBuilder: (context, openContainer) => CarCard(
        car: car,
        isFavorite: isFavorite,
        onToggleFavorite: onToggleFavorite,
        // OpenContainer ignores a second open while one is showing.
        onRent: () {
          unawaited(Haptics.selection());
          openContainer();
        },
      ),
      openBuilder: (context, _) => BookingPage(car: car),
    );
  }
}
