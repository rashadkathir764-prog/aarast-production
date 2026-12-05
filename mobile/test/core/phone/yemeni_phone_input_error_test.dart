import 'package:aarast_mobile/core/phone/yemeni_phone_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';

// D75: one rule for a typed phone number on every entry screen.
void main() {
  test('empty asks for the number, in the field own words', () {
    expect(yemeniPhoneInputError(''), 'رقم الجوال مطلوب');
    expect(
      yemeniPhoneInputError('  ', empty: 'اكتب الرقم اللي وصلتك عليه الدعوة'),
      'اكتب الرقم اللي وصلتك عليه الدعوة',
    );
  });

  test('a wrong number says so; a right one, grouped or not, passes', () {
    expect(yemeniPhoneInputError('123'), 'رقم الجوال غير صحيح');
    expect(yemeniPhoneInputError('777 123 456'), isNull);
    expect(yemeniPhoneInputError('777123456'), isNull);
  });

  // D158 (cancels D152 and the first step of Q-12): every valid number of
  // any country is taken. One written with its country code is sent as
  // E.164 and checked by the server; «نقبل الأرقام اليمنية فقط حاليًا» is
  // said no more.
  test('D158: a number of another country written with its code passes', () {
    for (final (abroad, e164) in [
      ('+966501234567', '+966501234567'),
      ('00966 50 123 4567', '+966501234567'),
      ('+971 50 123 4567', '+971501234567'),
      ('+96891234567', '+96891234567'),
      ('+201001234567', '+201001234567'),
      ('+690 7290', '+6907290'),
    ]) {
      expect(yemeniPhoneInputError(abroad), isNull, reason: abroad);
      expect(normalizeYemeniPhone(abroad), e164, reason: abroad);
    }
    // A Yemeni number written wrong, a foreign national number without its
    // code (NEW-924), and lengths no country has stay wrong numbers.
    for (final wrong in [
      '+967 77',
      '+9677771234567890',
      '0501234567',
      '12',
      '+123456',
      '+1234567890123456',
      '+0501234567',
    ]) {
      expect(
        yemeniPhoneInputError(wrong),
        'رقم الجوال غير صحيح',
        reason: wrong,
      );
      expect(yemeniPhoneRefusal(wrong), 'رقم الجوال غير صحيح', reason: wrong);
    }
    expect(yemeniPhoneInputError('+967 777 123 456'), isNull);
  });
}
