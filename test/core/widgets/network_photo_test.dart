import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/widgets/network_photo.dart';

void main() {
  testWidgets('caches on disk and decodes at the size it is drawn', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: NetworkPhoto(
          url: 'https://example.com/car.jpg',
          width: 56,
          height: 56,
          fallback: Icon(Icons.directions_car),
        ),
      ),
    );
    final image = tester.widget<CachedNetworkImage>(
      find.byType(CachedNetworkImage),
    );
    expect(image.imageUrl, 'https://example.com/car.jpg');
    expect(image.memCacheWidth, isNotNull);
    expect(image.memCacheWidth, lessThanOrEqualTo(56 * 4));
  });

  testWidgets('shows the fallback when there is no url', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: NetworkPhoto(url: '', fallback: Icon(Icons.directions_car)),
      ),
    );
    expect(find.byType(CachedNetworkImage), findsNothing);
    expect(find.byIcon(Icons.directions_car), findsOneWidget);
  });

  testWidgets('full-width photos decode at the screen width', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: NetworkPhoto(
          url: 'https://example.com/car.jpg',
          width: double.infinity,
          height: 180,
          fallback: SizedBox(),
        ),
      ),
    );
    final image = tester.widget<CachedNetworkImage>(
      find.byType(CachedNetworkImage),
    );
    expect(image.memCacheWidth, isNotNull);
    expect(image.memCacheWidth!.isFinite, isTrue);
  });
}
