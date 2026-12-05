import 'package:aarast_mobile/features/marketplace/widgets/provider_category_tiles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/preview_fonts.dart';

// D179-3: «التصنيفات» on the «الكل» page: a tile for each category with its
// name and how many it opens; a tap opens the category. The category's own
// picture waits on Rashad's word on its source (P4): until then its icon
// stands on the plan's soft colour.

const _tiles = [
  ProviderCategoryTile(id: 'halls', name: 'قاعة', count: 2),
  ProviderCategoryTile(id: 'photo', name: 'تصوير', count: 3),
  ProviderCategoryTile(id: 'food', name: 'وجبات', count: 1),
];

Future<String?> _pump(
  WidgetTester tester, {
  double width = 360,
  double scale = 1.3,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
  String? opened;
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: ProviderCategoryTiles(
            tiles: _tiles,
            onOpen: (id) => opened = id,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.tap(find.byKey(const ValueKey('provider-category-tile-photo')));
  return opened;
}

void main() {
  setUpAll(loadPreviewAppFonts);

  testWidgets('each tile says its category and count, and opens it', (
    tester,
  ) async {
    final opened = await _pump(tester);
    expect(find.text('التصنيفات'), findsOneWidget);
    expect(find.text('قاعة'), findsOneWidget);
    expect(find.text('3 مزوّدين'), findsOneWidget);
    expect(find.text('مزوّدان'), findsOneWidget);
    expect(opened, 'photo');
  });

  for (final (width, scale) in [(320.0, 1.3), (400.0, 1.0)]) {
    testWidgets('tiles stay whole at $width·$scale', (tester) async {
      await _pump(tester, width: width, scale: scale);
      expect(tester.takeException(), isNull);
      final tile = tester.getSize(
        find.byKey(const ValueKey('provider-category-tile-halls')),
      );
      expect(tile.width, greaterThanOrEqualTo(48));
      expect(tile.height, greaterThanOrEqualTo(48));
    });
  }

  testWidgets('no tiles, no section', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ProviderCategoryTiles(tiles: const [], onOpen: (_) {}),
      ),
    );
    expect(find.text('التصنيفات'), findsNothing);
  });
}
