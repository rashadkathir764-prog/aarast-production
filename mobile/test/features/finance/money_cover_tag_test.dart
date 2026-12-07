import 'package:aarast_mobile/features/finance/models/money_plan.dart';
import 'package:aarast_mobile/features/finance/widgets/money_cover_words.dart';
import 'package:flutter_test/flutter_test.dart';

// TEST-01 (planted fault 28): the short verdict the home and the money tab
// show (`moneyCoverTag`) was asserted nowhere, so «يكفي إن وصل الموعود»
// could become a bare «يكفي» unseen. MONEY_TERMS: «يكفي» alone is
// forbidden when the verdict is COVERED_IF_PLEDGES.

const _short = MoneyCoverageShort(amount: '400', title: 'القاعة', id: 'hall');
const _deepest = MoneyCoverageShort(
  amount: '1300',
  title: 'الفستان',
  id: 'dress',
);

String _money(Object? value) => '«$value»';

// Changed on purpose (D174-3): «ينقصك» is the money in hand's walk through
// the wedding (`withoutPledges`); it was the walk with the promised money.
MoneyCoverage _verdict(
  MoneyCoverageVerdict verdict, {
  MoneyCoverageRun inHand = const MoneyCoverageRun(),
}) => MoneyCoverage(verdict: verdict, withoutPledges: inHand);

void main() {
  test('each of the verdicts has its own tag', () {
    expect(moneyCoverTag(_verdict(MoneyCoverageVerdict.nothingDue), _money), (
      ok: true,
      conditional: false,
      words: 'يكفي',
    ));
    // D174 (MODEL R3): nothing before the wedding: the money suffices until it.
    expect(
      moneyCoverTag(_verdict(MoneyCoverageVerdict.nothingDueByWedding), _money),
      (ok: true, conditional: false, words: 'يكفي'),
    );
    expect(moneyCoverTag(_verdict(MoneyCoverageVerdict.covered), _money), (
      ok: true,
      conditional: false,
      words: 'يكفي',
    ));
    expect(
      moneyCoverTag(_verdict(MoneyCoverageVerdict.coveredIfPledges), _money),
      (ok: true, conditional: true, words: 'يكفي إن وصل الموعود'),
    );
    expect(
      moneyCoverTag(
        _verdict(
          MoneyCoverageVerdict.short,
          inHand: const MoneyCoverageRun(firstShort: _short, deepest: _deepest),
        ),
        _money,
      ),
      (ok: false, conditional: false, words: 'ينقصك «1300»'),
    );
  });

  test('short names the deepest dip, and the first one when there is no '
      'deeper', () {
    expect(
      moneyCoverTag(
        _verdict(
          MoneyCoverageVerdict.short,
          inHand: const MoneyCoverageRun(firstShort: _short),
        ),
        _money,
      ).words,
      'ينقصك «400»',
    );
  });

  test('the conditional verdict is never the bare word', () {
    final tag = moneyCoverTag(
      _verdict(MoneyCoverageVerdict.coveredIfPledges),
      _money,
    );
    expect(tag.conditional, isTrue);
    expect(tag.words, isNot('يكفي'));
  });

  test('«أخفِ المبالغ» hides the tag\'s figure, and only then', () {
    // Changed on purpose (EXPERIENCE §4, B12): the one mark «•••••••».
    expect(
      moneyCoverFigure('250000', currency: 'YER', hidden: true),
      '•••••••',
    );
    final shown = moneyCoverFigure('250000', currency: 'YER', hidden: false);
    expect(shown, isNot('•••••••'));
    expect(shown, contains('250'));
  });
}
