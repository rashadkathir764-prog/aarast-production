import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/preview_fonts.dart';

/// D202 and D203, Rashad 2026-12-09: every row on its own card, and a pair of
/// buttons that never grows to two-line buttons.
void main() {
  setUpAll(loadPreviewAppFonts);

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    double width = 360,
    double scale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 900);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          ),
        ),
        home: Scaffold(
          body: Padding(padding: const EdgeInsets.all(20), child: child),
        ),
      ),
    );
  }

  testWidgets('a list puts each row on its own card, apart', (tester) async {
    await pump(
      tester,
      const JourneyList(
        children: [
          SizedBox(key: ValueKey('a'), height: 40),
          SizedBox(key: ValueKey('b'), height: 40),
        ],
      ),
    );
    final cards = find.byType(JourneyBox);
    expect(cards, findsNWidgets(2));
    final first = tester.getRect(cards.at(0));
    final second = tester.getRect(cards.at(1));
    expect(second.top - first.bottom, AarastV3Space.x2);
    expect(find.byType(Divider), findsNothing);
  });

  JourneyButtonPair pair() => JourneyButtonPair(
    start: JourneyButton(
      key: const ValueKey('start'),
      label: 'حفظ الضيف',
      expand: true,
      large: true,
      onPressed: () {},
    ),
    end: JourneyButton(
      key: const ValueKey('end'),
      label: 'حفظ وإضافة التالي',
      expand: true,
      large: true,
      onPressed: () {},
    ),
  );

  testWidgets('a pair that fits sits side by side, one height', (tester) async {
    await pump(tester, pair(), width: 430);
    final start = tester.getRect(find.byKey(const ValueKey('start')));
    final end = tester.getRect(find.byKey(const ValueKey('end')));
    expect(start.top, end.top);
    expect(start.height, end.height);
    expect(start.left, greaterThan(end.left)); // RTL: the first on the right
  });

  testWidgets('a pair that does not fit stacks, one line each', (tester) async {
    await pump(tester, pair(), width: 320, scale: 1.3);
    final start = tester.getRect(find.byKey(const ValueKey('start')));
    final end = tester.getRect(find.byKey(const ValueKey('end')));
    expect(end.top, greaterThan(start.bottom));
    expect(start.width, end.width);
    expect(start.height, end.height);
    expect(tester.takeException(), isNull);
  });
}
