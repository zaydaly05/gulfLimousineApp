import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/motion/motion.dart';
import '../../../core/utils/image_decode.dart';

/// A car's photo, or a stock photo when it has none. Decorative: the car's
/// name is announced next to it. Fades in as it loads.
class CarPhoto extends StatelessWidget {
  final String? imageUrl;
  final double height;

  const CarPhoto({super.key, required this.imageUrl, this.height = 180});

  static const _stockPhoto =
      'https://images.unsplash.com/photo-1549399542-7e3f8b79c341?auto=format&fit=crop&w=800&q=80';

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    return ExcludeSemantics(
      child: url != null && url.isNotEmpty
          ? CachedNetworkImage(
              imageUrl: url,
              memCacheWidth: screenDecodeWidth(context),
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
              fadeInDuration: resolveDuration(context, MotionTokens.medium),
              fadeInCurve: MotionTokens.enter,
              placeholder: (context, url) =>
                  Container(height: height, color: Colors.grey.shade100),
              errorWidget: (_, _, _) => _fallback(context),
            )
          : _fallback(context),
    );
  }

  Widget _fallback(BuildContext context) {
    return Image.network(
      _stockPhoto,
      excludeFromSemantics: true,
      cacheWidth: screenDecodeWidth(context),
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        height: height,
        width: double.infinity,
        color: Colors.grey.shade900,
        child: const Center(
          child: Icon(Icons.directions_car, size: 80, color: Colors.orange),
        ),
      ),
    );
  }
}
