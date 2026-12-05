// D164 and D177 (Rashad 2026-12-04, 2026-12-05): the home and the guests
// place the hero's tag each in its own way, at every width and text size;
// the other heroes keep the rule that sends the tag to a line of its own on
// a narrow phone or a large text. NEW-875: a tag that is pressed is pressed
// in a 48 band.

import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _tag = ValueKey('hero-tag');
const _figure = ValueKey('plan-hero-figure');
const _footer = ValueKey('hero-footer');

Future<void> _pump(
  WidgetTester tester, {
  required double width,
  required double scale,
  JourneyHeroTagPlacement? placement,
  String label = 'التجهيز',
  VoidCallback? onTag,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 800);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
  final hero = placement == null
      ? JourneyPlanHero(
          figure: '48',
          title: 'يومًا على عرسك',
          subtitle: 'الخميس 21 يناير · 13 شعبان',
          tag: JourneyHeroTag(key: _tag, label: label, onTap: onTag),
          footer: const SizedBox(key: _footer, height: 6),
        )
      : JourneyPlanHero(
          figure: '48',
          title: 'يومًا على عرسك',
          subtitle: 'الخميس 21 يناير · 13 شعبان',
          tagPlacement: placement,
          tag: JourneyHeroTag(key: _tag, label: label, onTap: onTag),
          footer: const SizedBox(key: _footer, height: 6),
        );
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: JourneyProfileScope(
            profile: JourneyProfile.groom,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Align(alignment: Alignment.topCenter, child: hero),
            ),
          ),
        ),
      ),
    ),
  );
}

Rect _rect(WidgetTester tester, Key key) => tester.getRect(find.byKey(key));

void main() {
  group('the home: the tag in the bars row (D164)', () {
    for (final (width, scale) in [
      (320.0, 1.3),
      (360.0, 1.3),
      (400.0, 1.15),
      (400.0, 1.0),
    ]) {
      testWidgets('at $width and $scale', (tester) async {
        await _pump(
          tester,
          width: width,
          scale: scale,
          placement: JourneyHeroTagPlacement.footer,
          onTag: () {},
        );
        final tag = _rect(tester, _tag);
        final bars = _rect(tester, _footer);
        final figure = _rect(tester, _figure);
        // Under the figure, on the bars' line, at the row's far end.
        expect(tag.top, greaterThanOrEqualTo(figure.bottom));
        expect((tag.center.dy - bars.center.dy).abs(), lessThan(1));
        expect(tag.right, lessThanOrEqualTo(bars.left));
        // The bars take what the tag leaves of the row.
        expect(bars.right, closeTo(width - 16 - 16, 0.5));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('the guests: the tag beside the figure (D177)', () {
    for (final (width, scale) in [
      (320.0, 1.3),
      (360.0, 1.3),
      (400.0, 1.15),
      (400.0, 1.0),
    ]) {
      testWidgets('at $width and $scale', (tester) async {
        await _pump(
          tester,
          width: width,
          scale: scale,
          placement: JourneyHeroTagPlacement.beside,
          label: 'أرسل الدعوة لـ124 ضيفًا · 3 بدون رقم',
          onTag: () {},
        );
        final tag = _rect(tester, _tag);
        final figure = _rect(tester, _figure);
        // Never on a line of its own: its middle is within the figure's
        // height, on the side away from the figure.
        expect(tag.center.dy, greaterThan(figure.top));
        expect(tag.center.dy, lessThan(figure.bottom));
        expect(tag.right, lessThan(figure.left));
        expect(tester.takeException(), isNull);
      });
    }
  });

  // Not approved for the other heroes (tasks, money, provider): the rule
  // they had stays.
  testWidgets('another hero keeps its tag on a line of its own when narrow', (
    tester,
  ) async {
    await _pump(tester, width: 320, scale: 1.3);
    final tag = _rect(tester, _tag);
    final figure = _rect(tester, _figure);
    expect(tag.top, greaterThanOrEqualTo(figure.bottom));
    expect(tag.bottom, lessThanOrEqualTo(_rect(tester, _footer).top));
  });

  testWidgets('another hero keeps its tag on the figure row when wide', (
    tester,
  ) async {
    await _pump(tester, width: 420, scale: 1);
    final tag = _rect(tester, _tag);
    final figure = _rect(tester, _figure);
    expect(tag.bottom, lessThanOrEqualTo(figure.bottom + 1));
    expect(tag.right, lessThan(figure.left));
  });

  // NEW-875: the drawn pill stays its size; the press reaches 48.
  for (final scale in [1.0, 1.3]) {
    testWidgets('a pressed tag is touched in 48 at $scale', (tester) async {
      var taps = 0;
      await _pump(
        tester,
        width: 360,
        scale: scale,
        placement: JourneyHeroTagPlacement.footer,
        onTag: () => taps++,
      );
      final size = tester.getSize(find.byKey(_tag));
      expect(size.height, greaterThanOrEqualTo(AarastV3Size.touch));
      expect(size.width, greaterThanOrEqualTo(AarastV3Size.touch));
      // A press near the band's edge, off the pill, still counts.
      final rect = _rect(tester, _tag);
      await tester.tapAt(Offset(rect.center.dx, rect.top + 2));
      expect(taps, 1);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    });
  }
}
