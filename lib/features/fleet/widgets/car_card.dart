import 'dart:async';

import 'package:animations/animations.dart';
import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/motion/page_transitions.dart';
import '../../../core/theme/app_theme.dart';
import '../../bookings/views/booking_page.dart';
import 'car_photo.dart';
import 'favorite_heart_button.dart';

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
            Parallax(
              height: 180,
              child: CarPhoto(
                imageUrl: car['imageUrl']?.toString(),
                height: 180 * Parallax.overscan,
              ),
            ),
            PositionedDirectional(
              top: 8,
              end: 8,
              child: Material(
                color: Colors.white,
                shape: const CircleBorder(),
                child: FavoriteHeartButton(
                  tooltip: context.t('favorites'),
                  isFavorite: isFavorite,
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
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        _Spec(Icons.sell_outlined, '${car['brand']}'),
                        _Spec(
                          Icons.local_gas_station_outlined,
                          fuelLabel('${car['fuel_type']}'),
                        ),
                        _Spec(
                          Icons.event_seat_outlined,
                          '${car['seats'] ?? '-'} ${context.t('seats')}',
                        ),
                        if (avg != null)
                          _Spec(
                            Icons.star_rounded,
                            '${avg.toStringAsFixed(1)} ($count)',
                            color: AppTheme.accent,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      car['price'] as String,
                      style: const TextStyle(
                        color: AppTheme.accent,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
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

/// One detail of a car, with its icon.
class _Spec extends StatelessWidget {
  const _Spec(this.icon, this.text, {this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color ?? Colors.grey.shade600),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              color: color ?? Colors.grey.shade700,
              fontSize: 13,
            ),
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

  /// How long the card takes to expand into the booking page and back.
  static const containerDuration = Duration(milliseconds: 400);

  const RentableCarCard({
    super.key,
    required this.car,
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    final reduce = reduceMotion(context);
    return HoverLift(
      child: OpenContainer<void>(
        tappable: false,
        // The package has one duration for opening and closing: 400 ms keeps
        // the close within the routine-navigation ceiling.
        transitionDuration: reduce ? MotionTokens.short : containerDuration,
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
          // A second tap can't open twice: pushing the page cancels the
          // pointers still on the card.
          onRent: () {
            unawaited(Haptics.selection());
            if (reduceMotion(context)) {
              // The container zoom is motion; reduced motion gets a fade.
              unawaited(
                Navigator.of(context)
                    .push(fadeThroughRoute<void>((_) => BookingPage(car: car))),
              );
            } else {
              openContainer();
            }
          },
        ),
        openBuilder: (context, _) => BookingPage(car: car),
      ),
    );
  }
}
