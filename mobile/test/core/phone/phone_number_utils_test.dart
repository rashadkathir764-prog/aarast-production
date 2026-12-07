import 'package:aarast_mobile/core/phone/phone_number_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PhoneNumberUtils', () {
    const expected = '+967777758200';

    test('normalizes all supported Yemen mobile formats', () {
      expect(PhoneNumberUtils.normalizeOptional('777758200'), expected);
      expect(PhoneNumberUtils.normalizeOptional('0777758200'), expected);
      expect(PhoneNumberUtils.normalizeOptional('+967777758200'), expected);
      expect(PhoneNumberUtils.normalizeOptional('00967777758200'), expected);
    });

    test('converts Arabic and Persian digits before normalization', () {
      expect(PhoneNumberUtils.normalizeOptional('٧٧٧٧٥٨٢٠٠'), expected);
      expect(PhoneNumberUtils.normalizeOptional('۰۷۷۷۷۵۸۲۰۰'), expected);
    });

    test('removes common separators and produces a friendly display', () {
      final analysis = PhoneNumberUtils.analyze('(0777) 758-200');

      expect(analysis.normalizedPhone, expected);
      expect(analysis.displayPhone, '+967 777 758 200');
      expect(
        analysis.message,
        'رتّبنا الرقم هكذا: '
        '\u2066+967 777 758 200\u2069',
      );
      expect(analysis.isValid, isTrue);
    });

    test(
      'isolates a displayed phone before embedding it in Arabic RTL text',
      () {
        // The groups keep together on one line (no-break spaces).
        expect(
          PhoneNumberUtils.directionalDisplay(expected),
          '\u2066+967\u00a0777\u00a0758\u00a0200\u2069',
        );
        expect(
          'الهاتف: ${PhoneNumberUtils.directionalDisplay(expected)}',
          'الهاتف: \u2066+967\u00a0777\u00a0758\u00a0200\u2069',
        );
      },
    );

    // D158: a number written with its country code is a number of that
    // country, sent as E.164; the server checks it against the metadata.
    test('takes an international number written with its code', () {
      final analysis = PhoneNumberUtils.analyze('+966 50 123 4567');

      expect(analysis.normalizedPhone, '+966501234567');
      expect(analysis.isValid, isTrue);
      expect(analysis.message, isNull);
      expect(
        PhoneNumberUtils.normalizeYemeni('00966 50 123 4567'),
        '+966501234567',
      );
      expect(
        PhoneNumberUtils.areEquivalent('00966501234567', '+966 50 123 4567'),
        isTrue,
      );
    });

    test('keeps the country unknown for bare digits of another country', () {
      final analysis = PhoneNumberUtils.analyze('966501234567');

      expect(analysis.normalizedPhone, '966501234567');
      expect(analysis.isWarning, isTrue);
      expect(analysis.message, PhoneNumberUtils.internationalWarningMessage);
      expect(
        () => PhoneNumberUtils.normalizeYemeni('966501234567'),
        throwsFormatException,
      );
    });

    test('rejects malformed Yemen and non-phone text', () {
      expect(PhoneNumberUtils.analyze('+967967777758200').isInvalid, isTrue);
      expect(PhoneNumberUtils.analyze('call-me').isInvalid, isTrue);
    });

    test('allows an empty optional phone', () {
      final analysis = PhoneNumberUtils.analyze('  ');

      expect(analysis.isEmpty, isTrue);
      expect(PhoneNumberUtils.normalizeOptional('  '), isNull);
    });
  });
}
