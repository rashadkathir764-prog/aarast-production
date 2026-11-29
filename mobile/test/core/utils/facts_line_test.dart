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
