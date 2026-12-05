import 'package:flutter/widgets.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/utils/money_formatters.dart';
import '../models/money_plan.dart';
import '../models/wedding_cost.dart' show moneyValue;

// D103, D105: the money's verdict and the estimates' «if», said the same
// wherever the money is read (RA-MO-53).

/// The verdict: its sentence, what it rests on, and whether it is good news.
typedef MoneyCoverWords = ({bool ok, String main, String sub});

/// D174-3: «ينقصك» is the money in hand's walk through the wedding
/// (`withoutPledges`). A server before contract 2 said it on the walk with
/// the promised money, and may send nothing short on the other.
MoneyCoverageRun _shortRun(MoneyCoverage coverage) =>
    coverage.withoutPledges.firstShort != null
    ? coverage.withoutPledges
    : coverage.withPledges;

/// The promised money with a date that the account counted (D103), named
/// with its day: «باقي المهر (30 نوفمبر)».
String _countedPledges(MoneyCoverage coverage) => [
  for (final pledge in coverage.pledgesCounted)
    '${pledge.sourceName}${pledge.expectedAt == null ? '' : ' (${formatArabicDayMonth(pledge.expectedAt!)})'}',
].join(' و');

/// D105's «if» under the verdict: the estimates still expected, agreed at
/// their figures, and what the money in hand would then lack by the wedding
/// (Z) or leave (D174, MODEL R3: the money in hand alone, as «ينقصك» is;
/// the promised money is no part of it).
String moneyIfEstimatesWords(
  BuildContext context,
  MoneyCoverage coverage,
  String Function(Object? value) money,
) {
  final short = moneyValue(coverage.shortfallIfEstimates);
  final result = short > 0
      ? 'ينقصك ${money(short)}'
      : 'يبقى معك ${money(coverage.endAfterEstimates)}';
  return '${context.say('وإن اتفقت', 'وإن اتفقتِ')} على البنود المتبقية '
      'بتقديراتك (${money(coverage.estimatesLeft)})، $result.';
}

/// D113: the verdict as the home's money card says it, a short tag beside
/// what is left to pay: «تكفي», «تكفي بشرط الموعود» or «ينقصك X» (the
/// deepest the money falls, the money tab's own figure). The whole sentence
/// stays on the money tab ([moneyCoverWords]); the two come from the same
/// [coverage], so they never disagree.
typedef MoneyCoverTag = ({bool ok, bool conditional, String words});

/// The figure of [moneyCoverTag] («ينقصك 250,000 ر.ي»), whole (D173) and one
/// way on the home and on the money tab. «أخفِ المبالغ» hides it.
String moneyCoverFigure(
  Object? value, {
  required String currency,
  required bool hidden,
}) => hidden
    ? journeyHiddenAmount
    : fullMoneyParts(moneyValue(value), currencyCode: currency).plainText;

MoneyCoverTag moneyCoverTag(
  MoneyCoverage coverage,
  String Function(Object? value) money,
) {
  switch (coverage.verdict) {
    case MoneyCoverageVerdict.nothingDue:
    case MoneyCoverageVerdict.nothingDueByWedding:
    case MoneyCoverageVerdict.covered:
      return (ok: true, conditional: false, words: 'يكفي');
    case MoneyCoverageVerdict.coveredIfPledges:
      return (ok: true, conditional: true, words: 'يكفي إن وصل الموعود');
    case MoneyCoverageVerdict.short:
      final run = _shortRun(coverage);
      final deepest = run.deepest ?? run.firstShort!;
      return (
        ok: false,
        conditional: false,
        words: 'ينقصك ${money(deepest.amount)}',
      );
  }
}

/// D103's one verdict, in the money tab's words: the sentence, a second
/// line with what it rests on, and whether it is good news. One sentence for
/// «الملخص», «من وين» and the home's money card (D103: the same verdict
/// everywhere); [money] writes a figure the caller's way («أخفِ المبالغ»
/// included).
MoneyCoverWords moneyCoverWords(
  BuildContext context,
  MoneyCoverage coverage,
  String Function(Object? value) money,
) {
  final tail = <String>[
    for (final pledge in coverage.pledgesIgnored)
      'موعود ${pledge.sourceName} (${money(pledge.amount)}) '
          '${pledge.leftOut == MoneyPledgeLeftOut.late ? 'تأخر عن موعده' : 'بلا موعد'}، فلم نحسبه.',
    if (moneyValue(coverage.undated) > 0)
      '${money(coverage.undated)} عليك بدون موعد، حسبناها في النهاية.',
  ];
  final loan = coverage.hasLoan ? ' وسداد السُّلفة' : '';
  final until = coverage.lastDate == null
      ? ''
      : ' حتى ${formatArabicDayMonth(coverage.lastDate!)}';
  String when(MoneyCoverageShort short) => short.date == null
      ? 'في النهاية'
      : 'يوم ${formatArabicDayMonth(short.date!)}';
  // D103: what is missing is the deepest the money falls (what pays
  // everything on its day, the home's and the assistant's figure), said
  // from the day it first falls short.
  String shortWords(MoneyCoverageRun run) {
    final first = run.firstShort!;
    final deepest = run.deepest ?? first;
    if (deepest.id == first.id) {
      return '${money(first.amount)} ${when(first)} (${first.title})';
    }
    return '${money(deepest.amount)}، يبدأ ${when(first)} (${first.title})';
  }

  switch (coverage.verdict) {
    case MoneyCoverageVerdict.nothingDue:
      return (
        ok: true,
        main:
            'لا شيء عليك${moneyValue(coverage.cash) > 0 ? '، ومعك ${money(coverage.cash)}' : ''}',
        sub: '',
      );
    case MoneyCoverageVerdict.nothingDueByWedding:
      // D174 (MODEL R3): what is on him is after the wedding.
      return (ok: true, main: context.text.moneyNothingDueByWedding, sub: '');
    case MoneyCoverageVerdict.covered:
      return (
        ok: true,
        main:
            'معك ${money(coverage.cash)} يكفي دفعاتك$loan في مواعيدها$until، ويبقى ${money(coverage.withoutPledges.end)}',
        sub: tail.join(' '),
      );
    case MoneyCoverageVerdict.coveredIfPledges:
      final names = _countedPledges(coverage);
      final without = coverage.withoutPledges;
      return (
        ok: true,
        main: 'يكفي إن وصل موعود $names في موعده',
        sub: [
          if (without.firstShort != null) 'بدونه ينقصك ${shortWords(without)}.',
          ...tail,
        ].join(' '),
      );
    case MoneyCoverageVerdict.short:
      final run = _shortRun(coverage);
      final short = run.firstShort!;
      final promised = coverage.pledgesCounted.fold<num>(
        0,
        (sum, pledge) => sum + moneyValue(pledge.amount),
      );
      final late = [
        for (final pledge in coverage.pledgesCounted)
          if (pledge.expectedAt != null &&
              short.date != null &&
              pledge.expectedAt!.isAfter(short.date!))
            '${pledge.sourceName} يصل ${formatArabicDayMonth(pledge.expectedAt!)}',
      ];
      final totalCovers =
          moneyValue(coverage.cash) + promised >= moneyValue(coverage.total);
      return (
        ok: false,
        main: 'ينقصك ${shortWords(run)}',
        sub: [
          if (totalCovers && late.isNotEmpty)
            'المجموع يكفي، لكن موعود ${late.join(' و')}، بعد الموعد.'
          else
            'معك ${money(coverage.cash)}.',
          ...tail,
        ].join(' '),
      );
  }
}
