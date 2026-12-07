import 'currency_label.dart';
import 'keep_currency_on_line.dart';

/// An amount ready to show: its digits, and its currency written and said.
class MoneyParts {
  const MoneyParts({
    required this.number,
    required this.currency,
    required this.spokenCurrency,
  });

  /// The digits as shown, whole: «250,000», «2,500,000».
  final String number;
  final String currency;
  final String spokenCurrency;

  /// The amount as text, kept on one line ([keepCurrencyOnLine]).
  String get plainText => keepCurrencyOnLine('$number $currency');

  String get semanticText => '$number $spokenCurrency';

  /// A directionally isolated representation for embedding inside Arabic text.
  ///
  /// An RTL isolate around the whole, so it reads «100,000 ر.ي» as Arabic
  /// does, the number at the start; the digits are their own LTR isolate,
  /// so a minus sign or a neighbour never reorders them. An outer LTR
  /// isolate showed «ر.ي 100,000» in a notice's line (seen on a phone).
  String get directionalText =>
      _isolateRtl(keepCurrencyOnLine('${_isolateLtr(number)} $currency'));
}

// The app's money in one way (D173, Rashad 2026-12-05: «ممنوع أي مكان يعرض
// أرقامًا ليست كاملة»): every amount whole, «2,500,000 ر.ي», on a summary, a
// card, a row, a notice and a shared text alike. No «مليون», no «ألف», no
// tenth of a million: where room is short the figure shrinks or drops under
// its title, it is never shortened. This cancels the short and the sum-safe
// ways (D136, the design critique's م2).

/// [value] in full, «1,250,000 ر.ي». Never rounded: a stored pre-Q25
/// fraction is kept («700.25»).
MoneyParts fullMoneyParts(num value, {required String currencyCode}) {
  final negative = value < 0 ? '-' : '';
  return MoneyParts(
    number: '$negative${_formatExactMoney(value.abs())}',
    currency: currencyLabelAr(currencyCode),
    spokenCurrency: currencySpokenLabelAr(currencyCode),
  );
}

/// [fullMoneyParts], isolated for Arabic text.
String formatFullMoney(num value, {required String currencyCode}) {
  return fullMoneyParts(value, currencyCode: currencyCode).directionalText;
}

/// An amount the server sends as text («550000», «550,000») in full, «550,000
/// ر.ي»; null when it is not a number. The one reading of an offer's or a
/// service's price (critique ب2: five copies of it, each its own way).
String? fullMoneyFromText(String? amount, String? currency) {
  final value = num.tryParse(amount?.replaceAll(',', '').trim() ?? '');
  if (value == null) return null;
  return fullMoneyParts(
    value,
    currencyCode: currencyCodeFromDisplayInput(currency),
  ).plainText;
}

/// [value]'s digits grouped by thousands, «1,250,000», without a currency.
String formatMoneyNumber(num value) => _formatMoney(value);

String stripMoneyDirectionalityMarks(String value) {
  return value
      .replaceAll('\u{00a0}', ' ')
      .replaceAll('\u{2066}', '')
      .replaceAll('\u{2067}', '')
      .replaceAll('\u{2068}', '')
      .replaceAll('\u{2069}', '')
      .replaceAll('\u{200e}', '')
      .replaceAll('\u{200f}', '');
}

String _isolateLtr(String value) => '\u{2066}$value\u{2069}';

String _isolateRtl(String value) => '\u{2067}$value\u{2069}';

// Q25 keeps new input whole; stored pre-Q25 amounts have two decimal places
// and must still be read exactly (RA-MO-52), including a rest below one rial.
String _formatExactMoney(num value) {
  final fixed = value.toStringAsFixed(2).split('.');
  final fraction = fixed[1].replaceFirst(RegExp(r'0+$'), '');
  final whole = _formatMoney(int.parse(fixed[0]));
  return fraction.isEmpty ? whole : '$whole.$fraction';
}

String _formatMoney(num value) {
  final rounded = value.round();
  final negative = rounded < 0;
  final digits = rounded.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return '${negative ? '-' : ''}$buffer';
}
