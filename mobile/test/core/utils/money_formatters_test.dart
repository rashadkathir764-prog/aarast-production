import 'package:aarast_mobile/core/utils/money_formatters.dart';
import 'package:flutter_test/flutter_test.dart';

// The design critique's blockers (2026-11-14): «باقي 1.3 مليون» refused the
// 1,300,000 typed from it (م1), offers of 1,250,000 and 1,340,000 read alike
// (ب1), and rounded figures that did not add up (م2). D173 (Rashad,
// 2026-12-05): one formatter, one way: every amount whole.

void main() {
  test('amounts preserve stored legacy fractions', () {
    for (final entry in <num, String>{
      1000.50: '1,000.5',
      700.25: '700.25',
      0.25: '0.25',
      -0.25: '-0.25',
    }.entries) {
      expect(
        fullMoneyParts(entry.key, currencyCode: 'YER').number,
        entry.value,
      );
    }
    expect(fullMoneyFromText('700.25', 'YER'), contains('700.25'));
  });
  test('a record amount is written whole (م1)', () {
    expect(
      fullMoneyParts(1250000, currencyCode: 'YER').plainText,
      '1,250,000\u{00a0}ر.ي',
    );
    expect(
      fullMoneyParts(-450000, currencyCode: 'SAR').plainText,
      '-450,000\u{00a0}ر.س',
    );
    expect(
      stripMoneyDirectionalityMarks(
        formatFullMoney(999999, currencyCode: 'YER'),
      ),
      // Stripped for reading back: its no-break spaces become plain.
      '999,999 ر.ي',
    );
  });

  test('two offers that differ never read alike (ب1)', () {
    expect(
      fullMoneyFromText('1250000', 'YER'),
      isNot(fullMoneyFromText('1340000', 'YER')),
    );
    expect(fullMoneyFromText('1,250,000', null), '1,250,000\u{00a0}ر.ي');
    expect(fullMoneyFromText('', 'YER'), isNull);
    expect(fullMoneyFromText('abc', 'YER'), isNull);
  });

  // D173: no «مليون», no «ألف», no tenth of a million, in any reading:
  // the plain text, the screen reader's and the one isolated in Arabic.
  test('D173: every amount is written whole, never «مليون» or «ألف»', () {
    for (final entry in <num, String>{
      2500000: '2,500,000',
      3000000: '3,000,000',
      1500000: '1,500,000',
      1450000: '1,450,000',
      100000000: '100,000,000',
      250000: '250,000',
      800000: '800,000',
      2000: '2,000',
      900: '900',
    }.entries) {
      final parts = fullMoneyParts(entry.key, currencyCode: 'YER');
      expect(parts.number, entry.value);
      expect(parts.plainText, '${entry.value}\u{00a0}ر.ي');
      expect(parts.semanticText, '${entry.value} ريال يمني');
      expect(
        stripMoneyDirectionalityMarks(parts.directionalText),
        '${entry.value} ر.ي',
      );
    }
    expect(
      fullMoneyParts(-2500000, currencyCode: 'YER').plainText,
      '-2,500,000\u{00a0}ر.ي',
    );
  });
}
