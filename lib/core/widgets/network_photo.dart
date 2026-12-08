import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../utils/image_decode.dart';

/// A decorative photo from the web: cached on disk (no re-download on the
/// next launch) and decoded at the size it is drawn, not the file's size.
/// Shows [fallback] when there is no [url] or it fails to load.
class NetworkPhoto extends StatelessWidget {
  const NetworkPhoto({
    super.key,
    required this.url,
    required this.fallback,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  final String? url;
  final Widget fallback;

  /// Drawn width; null or infinite means the full screen width.
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final url = this.url;
    if (url == null || url.isEmpty) return fallback;
    final width = this.width;
    return ExcludeSemantics(
      child: CachedNetworkImage(
        imageUrl: url,
        width: width,
        height: height,
        fit: fit,
        memCacheWidth: width == null || !width.isFinite
            ? screenDecodeWidth(context)
            : decodeWidth(context, width),
        errorWidget: (_, _, _) => fallback,
      ),
    );
  }
}
