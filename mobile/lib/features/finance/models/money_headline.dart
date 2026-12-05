// The money's headline (docs/project/MONEY_TERMS.md): what the money tab's
// summary says, read from the one server picture (C2). Each figure names the
// field it comes from; nothing here adds or subtracts what the server did not.
// The verdict is said by `moneyCoverTag` (widgets/money_cover_words.dart) and
// the budget by `moneyBudgetCells`; this model holds neither.

import 'money_summary.dart';
import 'wedding_cost.dart' show moneyValue;

class MoneyHeadline {
  const MoneyHeadline({
    required this.lead,
    required this.mahrPart,
    required this.agreementsPart,
    required this.paid,
    required this.agreed,
  });

  /// What is left to pay: on the owner (`outstanding.owner`) for the owner,
  /// on the whole wedding (`outstanding.total`) for anyone else.
  final num lead;

  /// Of [lead], the mahr (`outstanding.ownerMahr`); zero when none, and
  /// always zero for a reader who is not the owner.
  final num mahrPart;

  /// Of [lead], the owner's agreements apart from the mahr.
  final num agreementsPart;

  /// The bar's one meaning: paid (`costs.paid`) of agreed (`costs.total`).
  final num paid;
  final num agreed;

  /// 0..1; zero without agreements.
  double get paidShare =>
      agreed <= 0 ? 0 : (paid / agreed).clamp(0, 1).toDouble();
}

/// The headline of [summary] for a reader who [readerIsOwner] or not.
MoneyHeadline moneyHeadline(
  MoneySummary summary, {
  required bool readerIsOwner,
}) {
  final outstanding = summary.outstanding;
  final lead = moneyValue(
    readerIsOwner
        ? (outstanding?.owner ?? summary.costs.outstanding)
        : (outstanding?.total ?? summary.costs.outstanding),
  );
  final mahrPart = readerIsOwner ? moneyValue(outstanding?.ownerMahr) : 0;
  return MoneyHeadline(
    lead: lead,
    mahrPart: mahrPart,
    agreementsPart: readerIsOwner ? lead - mahrPart : lead,
    paid: moneyValue(summary.costs.paid),
    agreed: moneyValue(summary.costs.total),
  );
}
