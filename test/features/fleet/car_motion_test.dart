import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/fleet/widgets/favorite_heart_button.dart';

class _Host extends StatefulWidget {
  final bool reduce;
  const _Host({this.reduce = false});
  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  bool fav = false;
  @override
  Widget build(BuildContext context) => MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: widget.reduce),
      child: child!,
    ),
    home: Scaffold(
      body: Center(
        child: FavoriteHeartButton(
          isFavorite: fav,
          tooltip: 'Favorites',
          onPressed: () => setState(() => fav = !fav),
        ),
      ),
    ),
  );
}

double _scale(WidgetTester tester) {
  final finder = find.descendant(
    of: find.byType(FavoriteHeartButton),
    matching: find.byType(ScaleTransition),
  );
  if (finder.evaluate().isEmpty) return 1.0;
  return tester.widget<ScaleTransition>(finder.first).scale.value;
}

void main() {
  testWidgets(
    'FavoriteHeartButton keeps selected semantics and scales without exceeding 1.15',
    (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(const _Host());
      expect(
        tester.getSemantics(find.byType(IconButton)),
        isSemantics(isButton: true, hasSelectedState: true, isSelected: false),
      );
      await tester.tap(find.byType(IconButton));
      var maxScale = 1.0;
      for (var i = 0; i < 25; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        final s = _scale(tester);
        if (s > maxScale) maxScale = s;
      }
      await tester.pumpAndSettle();
      expect(maxScale, greaterThan(1.0));
      expect(maxScale, lessThanOrEqualTo(1.15));
      expect(_scale(tester), 1.0);
      expect(
        tester.getSemantics(find.byType(IconButton)),
        isSemantics(isButton: true, hasSelectedState: true, isSelected: true),
      );
      handle.dispose();
    },
  );

  testWidgets('FavoriteHeartButton does not scale when reduce motion is on', (
    tester,
  ) async {
    await tester.pumpWidget(const _Host(reduce: true));
    await tester.tap(find.byType(IconButton));
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(_scale(tester), 1.0);
    }
    await tester.pumpAndSettle();
  });
}
