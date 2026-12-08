// A pixel picture drawn on Windows: Linux CI rasterizes fonts differently
// and runs `--exclude-tags golden` (dart_test.yaml).
@Tags(['golden'])
library;

import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/preview_fonts.dart';

// Google Play's 1024×500 feature graphic (docs/deployment/STORE_LISTING.md),
// drawn by the app's own wordmark so the letters join as in the app and the
// colours are the D180 tokens. Redraw with --update-goldens and copy
// out/feature_graphic.png to the store.
void main() {
  setUpAll(loadPreviewAppFonts);

  testWidgets('feature graphic 1024x500', (tester) async {
    tester.view.physicalSize = const Size(1024, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Material(
            color: AarastV3Color.primary,
            // The groom's home hero ground (JourneyHero): primaryDark in the
            // top corner at the reading end, opening to primary.
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topEnd,
                  end: AlignmentDirectional.bottomStart,
                  colors: [AarastV3Color.primaryDark, AarastV3Color.primary],
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const JourneyWordmark(
                      size: 132,
                      color: AarastV3Color.paper,
                    ),
                    const SizedBox(height: AarastV3Space.x6),
                    Text(
                      'عرسك كله في مكان واحد',
                      textScaler: TextScaler.noScaling,
                      textAlign: TextAlign.center,
                      style: JourneyType.of(
                        40,
                        weight: JourneyType.bold,
                        color: AarastV3Color.paper.withValues(alpha: 0.86),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await expectLater(
      find.byType(Material).first,
      matchesGoldenFile('out/feature_graphic.png'),
    );
  });
}
