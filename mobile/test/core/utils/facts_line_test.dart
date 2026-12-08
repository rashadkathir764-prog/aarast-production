import 'package:aarast_mobile/core/utils/facts_line.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A no-break space, written so a reader sees it.
const _nb = '\u{a0}';

void main() {
  test(
    'a short fact keeps its words together; the line breaks after a dot',
    () {
      expect(
        factsLine(['بعد 5 أيام', 'الدفعة الثانية', 'على الوالد']),
        'بعد${_nb}5$_nbأيام$_nb· الدفعة$_nbالثانية$_nb· على$_nbالوالد',
      );
    },
  );

  test('a fact longer than three words still wraps, so it is never cut', () {
    expect(
      factsLine(['قاعة سبأ الكبرى للمناسبات', 'حدة']),
      'قاعة سبأ الكبرى للمناسبات$_nb· حدة',
    );
  });

  // A request's line («بعد 5 أيام · عليك») inside a row's line: its two
  // words between ordinary spaces read as one short fact, and every break
  // after its dots turned into a no-break space, so the line could not wrap.
  test('a facts line used as a fact keeps its breaks', () {
    final inner = factsLine(['بعد 5 أيام', 'عليك']);
    final outer = factsLine(['سلمى', inner]);
    expect(outer, 'سلمى$_nb· $inner');
    expect(outer.split(' ').length, 3, reason: 'a break after each dot');
  });

  // The 2026-12-09 walk at 320 / 1.3: «المتبقي 1,500,000 ر.ي» glued whole
  // was wider than the row's words, and a word wider than its line breaks
  // at any letter: «لمتبقي 1,500,000» with «ر.ي» on the next line. The
  // amount is already one piece; the label may break before it.
  test('a fact holding an amount may break before it, never inside it', () {
    const amount = '1,500,000$_nbر.ي';
    expect(
      factsLine(['المتبقي $amount', 'من 10 سبتمبر']),
      'المتبقي $amount$_nb· من${_nb}10$_nbسبتمبر',
    );
    // The label's own words stay together; the one break is before it.
    expect(factsLine(['المتبقي عليك $amount']), 'المتبقي$_nbعليك $amount');
  });

  testWidgets('drawn narrow, an amount stays whole on its line', (
    tester,
  ) async {
    const amount = '1,500,000$_nbر.ي';
    final line = factsLine(['المتبقي $amount', 'من 10 سبتمبر']);
    final painter = TextPainter(
      text: TextSpan(text: line, style: const TextStyle(fontSize: 16)),
      textDirection: TextDirection.rtl,
      // The test font draws every letter 16 wide: the amount and its dot
      // (15) fit, the label with them (23) does not.
    )..layout(maxWidth: 260);
    final at = line.indexOf(amount);
    final first = painter.getLineBoundary(TextPosition(offset: at));
    expect(
      first.end >= at + amount.length,
      isTrue,
      reason: 'the amount broke: «${line.substring(first.start, first.end)}»',
    );
    expect(
      painter.getLineBoundary(const TextPosition(offset: 0)).end >
          'المتبقي'.length,
      isTrue,
      reason: 'the label broke inside itself',
    );
    painter.dispose();
  });

  test('empty facts are left out, and one fact has no dot', () {
    expect(factsLine(['', '  ', 'عليك']), 'عليك');
    expect(factsLine(const []), '');
  });

  // The defect itself, drawn: at a phone's width a line that cannot fit
  // breaks after a dot, so «على» and «الوالد» stay on one line.
  testWidgets('drawn narrow, a line breaks only between facts', (tester) async {
    final line = factsLine(['بعد 5 أيام', 'الدفعة الثانية', 'على الوالد']);
    final painter = TextPainter(
      text: TextSpan(text: line, style: const TextStyle(fontSize: 16)),
      textDirection: TextDirection.rtl,
    )..layout(maxWidth: 200);
    final metrics = painter.computeLineMetrics();
    expect(metrics.length, greaterThan(1));
    // Each drawn line holds whole facts: none starts or ends inside one.
    var offset = 0;
    for (final lineMetrics in metrics) {
      final end = painter.getLineBoundary(TextPosition(offset: offset)).end;
      final drawn = line.substring(offset, end).trim();
      expect(drawn.startsWith('·'), isFalse, reason: drawn);
      for (final fact in [
        'بعد${_nb}5$_nbأيام',
        'الدفعة$_nbالثانية',
        'على$_nbالوالد',
      ]) {
        final at = line.indexOf(fact);
        final inside = at > offset && at < end && at + fact.length > end;
        expect(inside, isFalse, reason: '«$fact» cut at the end of «$drawn»');
      }
      offset = end;
      if (lineMetrics.lineNumber == metrics.length - 1) break;
    }
  });
}
