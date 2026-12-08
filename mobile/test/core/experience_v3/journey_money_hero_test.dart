import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../support/app_text_scale.dart';
import '../../support/preview_fonts.dart';

// D176 and Rashad on 2026-12-06 («كروت الهيروهات كلها كبيرة»): one compact
// money hero for the home and the money tab's summary, payments and items
// (EXPERIENCE §3.0, BUILD_PLAN B6 «money heroes share one size», ACCEPTANCE
// V2): at most 112 high on a 400 phone at text 1.15, at most 150 on a 320
// phone at text 1.3, the same height in the four places, every figure whole
// (D173), and with the amounts hidden the verdict keeps its word (Q10).

/// Omar (S7) in each place, as the approved pictures draw him.
final _heroes = <String, JourneyMoneyHero Function({bool hidden})>{
  'summary': ({bool hidden = false}) => JourneyMoneyHero(
    title: 'عليك حتى العرس',
    figure: 4470000,
    currency: 'YER',
    hidden: hidden,
    verdict: const JourneyMoneyVerdict(
      words: 'ينقصك',
      amount: 3120000,
      tone: JourneyMoneyVerdictTone.danger,
      icon: LucideIcons.x,
    ),
    parts: const [JourneyMoneyPart(9300000, JourneyMoneyTone.over)],
    columns: const [
      JourneyMoneyColumn(
        label: 'دُفع',
        value: 4750000,
        dot: JourneyMoneyTone.paid,
      ),
      JourneyMoneyColumn(
        label: 'فوق الميزانية',
        value: 170000,
        dot: JourneyMoneyTone.over,
        danger: true,
      ),
      JourneyMoneyColumn(label: 'الميزانية', value: 9300000),
    ],
  ),
  'home': ({bool hidden = false}) => JourneyMoneyHero(
    title: 'عليك حتى العرس',
    figure: 4470000,
    currency: 'YER',
    hidden: hidden,
    corner: JourneyMoneyHideToggle(hidden: hidden, onToggle: () {}),
    verdict: const JourneyMoneyVerdict(
      words: 'ينقصك',
      amount: 3120000,
      tone: JourneyMoneyVerdictTone.danger,
      icon: LucideIcons.x,
    ),
    parts: const [JourneyMoneyPart(9300000, JourneyMoneyTone.over)],
    columns: const [
      JourneyMoneyColumn(
        label: 'دُفع',
        value: 4750000,
        dot: JourneyMoneyTone.paid,
      ),
      JourneyMoneyColumn(
        label: 'فوق الميزانية',
        value: 170000,
        dot: JourneyMoneyTone.over,
        danger: true,
      ),
      JourneyMoneyColumn(label: 'الميزانية', value: 9300000),
    ],
  ),
  'payments': ({bool hidden = false}) => JourneyMoneyHero(
    title: 'عليك حتى العرس',
    titleDot: JourneyMoneyTone.owed,
    figure: 4470000,
    currency: 'YER',
    hidden: hidden,
    parts: const [
      JourneyMoneyPart(5750000, JourneyMoneyTone.paid),
      JourneyMoneyPart(4470000, JourneyMoneyTone.owed),
    ],
    columns: const [
      JourneyMoneyColumn(
        label: 'دفعت أنت',
        value: 5750000,
        dot: JourneyMoneyTone.paid,
      ),
      JourneyMoneyColumn(
        label: 'بعد العرس',
        value: 0,
        dot: JourneyMoneyTone.free,
      ),
      JourneyMoneyColumn(label: 'على غيرك', value: 1450000),
    ],
  ),
  'items': ({bool hidden = false}) => JourneyMoneyHero(
    title: 'ميزانية التجهيزات',
    figure: 9300000,
    currency: 'YER',
    hidden: hidden,
    verdict: const JourneyMoneyVerdict(
      words: 'فوقها بـ',
      amount: 170000,
      joined: true,
      tone: JourneyMoneyVerdictTone.danger,
      icon: LucideIcons.alertTriangle,
    ),
    parts: const [
      JourneyMoneyPart(4750000, JourneyMoneyTone.paid),
      JourneyMoneyPart(3920000, JourneyMoneyTone.owed),
      JourneyMoneyPart(630000, JourneyMoneyTone.free),
      JourneyMoneyPart(170000, JourneyMoneyTone.over),
    ],
    columns: const [
      JourneyMoneyColumn(
        label: 'دُفع',
        value: 4750000,
        dot: JourneyMoneyTone.paid,
      ),
      JourneyMoneyColumn(
        label: 'لم يُدفع بعد',
        value: 3920000,
        dot: JourneyMoneyTone.owed,
      ),
      JourneyMoneyColumn(
        label: 'تقديرات باقية',
        value: 800000,
        dot: JourneyMoneyTone.free,
      ),
    ],
  ),
};

Future<double> _height(
  WidgetTester tester,
  Widget hero, {
  required double width,
  required double scale,
}) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 800),
          textScaler: appTextScaler(scale),
        ),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AarastV3Space.x4),
              child: Align(
                alignment: Alignment.topCenter,
                child: KeyedSubtree(key: const ValueKey('hero'), child: hero),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
  return tester.getSize(find.byKey(const ValueKey('hero'))).height;
}

void main() {
  setUpAll(loadPreviewAppFonts);

  testWidgets('the four heroes are one size, at most 112 at 400 / 1.15', (
    tester,
  ) async {
    final heights = <String, double>{};
    for (final entry in _heroes.entries) {
      heights[entry.key] = await _height(
        tester,
        entry.value(),
        width: 400,
        scale: 1.15,
      );
    }
    for (final entry in heights.entries) {
      expect(entry.value, lessThanOrEqualTo(112), reason: entry.key);
    }
    final tallest = heights.values.reduce((a, b) => a > b ? a : b);
    final shortest = heights.values.reduce((a, b) => a < b ? a : b);
    expect(tallest - shortest, lessThanOrEqualTo(1), reason: '$heights');
  });

  // Rashad, 2026-12-08: «المتاح والميزانية بيزحموا إذا كبرت المبالغ». Four
  // columns in the hundreds of millions on the narrowest phone, large text:
  // nothing overflows, each figure stays whole, and the hero keeps its size.
  testWidgets('four columns of hundreds of millions fit at 320 / 1.3', (
    tester,
  ) async {
    final height = await _height(
      tester,
      const JourneyMoneyHero(
        title: 'عليك حتى العرس',
        figure: 987654321,
        currency: 'YER',
        parts: [
          JourneyMoneyPart(450000000, JourneyMoneyTone.paid),
          JourneyMoneyPart(537654321, JourneyMoneyTone.owed),
        ],
        columns: [
          JourneyMoneyColumn(
            label: 'دُفع',
            value: 450000000,
            dot: JourneyMoneyTone.paid,
          ),
          JourneyMoneyColumn(
            label: 'لم يُدفع بعد',
            value: 537654321,
            dot: JourneyMoneyTone.owed,
          ),
          JourneyMoneyColumn(
            label: 'تقديرات باقية',
            value: 123456789,
            dot: JourneyMoneyTone.free,
          ),
          JourneyMoneyColumn(label: 'الميزانية', value: 999999999),
        ],
      ),
      width: 320,
      scale: 1.3,
    );
    expect(height, lessThanOrEqualTo(150));
    for (final figure in [
      '450,000,000',
      '537,654,321',
      '123,456,789',
      '999,999,999',
    ]) {
      final text = find.textContaining(figure);
      expect(text, findsOneWidget, reason: figure);
      // Whole: the row gives the figure the width it needs (it only scales).
      final painted = tester.renderObject<RenderParagraph>(text);
      expect(painted.didExceedMaxLines, isFalse, reason: figure);
    }
  });

  testWidgets('at most 150 at 320 / 1.3, every figure whole', (tester) async {
    for (final entry in _heroes.entries) {
      final height = await _height(
        tester,
        entry.value(),
        width: 320,
        scale: 1.3,
      );
      expect(height, lessThanOrEqualTo(150), reason: entry.key);
      expect(
        find.text('4,470,000 ر.ي').evaluate().length +
            find.text('9,300,000 ر.ي').evaluate().length,
        greaterThanOrEqualTo(1),
        reason: entry.key,
      );
      expect(find.textContaining('مليون'), findsNothing);
    }
  });

  testWidgets('hidden: every amount is the mark, the verdict keeps its word', (
    tester,
  ) async {
    await _height(
      tester,
      _heroes['summary']!(hidden: true),
      width: 400,
      scale: 1.15,
    );
    expect(find.textContaining('4,470,000'), findsNothing);
    expect(find.textContaining('3,120,000'), findsNothing);
    // The figure and each column's value, each its own text (2026-12-08).
    expect(find.text(journeyHiddenAmount), findsWidgets);
    expect(find.textContaining('ينقصك'), findsOneWidget);
  });

  testWidgets('an unknown figure is «—», never «0 ر.ي»', (tester) async {
    await _height(
      tester,
      const JourneyMoneyHero(
        title: 'عليك حتى العرس',
        figure: 2500000,
        currency: 'YER',
        parts: [],
        columns: [JourneyMoneyColumn(label: 'بعد العرس', value: null)],
      ),
      width: 400,
      scale: 1.15,
    );
    // The label over its value (2026-12-08).
    expect(find.text('بعد العرس'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    expect(find.textContaining('0 ر.ي'), findsNothing);
  });
}
