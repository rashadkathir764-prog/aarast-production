import 'package:flutter/widgets.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../models/money_summary.dart';
import '../models/wedding_cost.dart' show moneyValue;

// D163, D176, D184 (5) and the compact hero of 2026-12-06: what each money
// hero says, read from the one server picture (C2). The home and the summary
// carry [moneySummaryHero], the payments [moneyPaymentsHero], the items
// [moneyItemsHero]; one component draws them all (JourneyMoneyHero). Every
// figure is a field of docs/project/money/MODEL.md §4; nothing here adds
// what the server did not, except the bar's parts, which only split the
// prep budget the server's figures already add up to (MODEL §5).

/// D170 (MODEL R4): the prep budget, never with the mahr. Null when it is
/// not known: no budget, or the mahr inside it not agreed yet. A server
/// before contract 2 sends no `prepBudget`; there the entered budget is the
/// prep budget unless it holds the mahr.
num? moneyPrepBudget(MoneySummary summary) {
  final budget = summary.budget;
  if (budget.prepBudget case final prep?) return moneyValue(prep);
  if (budget.total == null) return null;
  if (!budget.includesMahr) return moneyValue(budget.total);
  final mahr = summary.mahr;
  if (mahr == null) return null;
  return moneyValue(budget.total) - moneyValue(mahr.total);
}

/// The prep items' expected cost (agreed plus the estimates left).
num moneyPrepExpected(MoneySummary summary) => summary.expected == null
    ? summary.weddingAgreed
    : moneyValue(summary.expected!.wedding.expected);

/// What is on the owner up to the wedding (MODEL R2), or everything on him
/// from a server before contract 2.
num moneyOwedByWedding(MoneySummary summary) {
  final outstanding = summary.outstanding;
  return moneyValue(
    outstanding?.ownerByWedding ??
        outstanding?.owner ??
        summary.costs.outstanding,
  );
}

/// The owner's overdue dates on the wedding (not the loans).
num moneyOwnerOverdue(MoneySummary summary) => summary.obligations
    .where((line) => line.isOverdue && line.ownerMoney && !line.isLoan)
    .fold<num>(0, (sum, line) => sum + moneyValue(line.amount));

/// «العريس» or «العروس», for a member who reads someone else's plan.
String _ownerName(BuildContext context) => context.planWord('العريس', 'العروس');

/// The home's and the summary's hero (EXPERIENCE §3.0): what is on the
/// owner up to the wedding, the verdict beside it, and the prep budget's
/// bar: paid, the rest of the expected cost, what is free (all red when
/// over). With no prep budget known: paid and agreed (D163).
JourneyMoneyHero moneySummaryHero(
  BuildContext context,
  MoneySummary summary, {
  required bool hidden,
  VoidCallback? onTap,
  VoidCallback? onSources,
  Widget? corner,
  Key? key,
}) {
  final text = context.text;
  final gender = context.gender;
  final owner = context.journeyProfile.readerIsOwner;
  final owed = moneyOwedByWedding(summary);
  final coverage = owner ? summary.coverage : null;
  String? words;
  JourneyMoneyVerdict? verdict;
  var tap = onTap;
  if (coverage == null) {
    // MODEL R3: something on him and nothing recorded to pay it with.
    // «Something» is all that is on him (review 2026-12-06): a deferred
    // mahr after the wedding, nothing before it, read «لا شيء عليك».
    final onHimAll = moneyValue(summary.outstanding?.owner ?? owed);
    if (owner &&
        onHimAll > 0 &&
        summary.funding != null &&
        summary.funding!.sourcesCount == 0) {
      verdict = JourneyMoneyVerdict(
        words: text.moneyVerdictNoSources(gender),
        tone: JourneyMoneyVerdictTone.quiet,
        icon: LucideIcons.piggyBank,
      );
      tap = onSources;
    } else if (owner && onHimAll <= 0 && moneyValue(summary.costs.total) > 0) {
      words = text.moneyNothingOnYou(gender);
    }
  } else {
    switch (coverage.verdict) {
      case MoneyCoverageVerdict.nothingDue:
        words = moneyValue(coverage.estimatesLeft) > 0
            ? text.moneyNothingOnYouNow(gender)
            : text.moneyNothingOnYou(gender);
      case MoneyCoverageVerdict.nothingDueByWedding:
        words = text.moneyNothingDueByWedding;
      case MoneyCoverageVerdict.covered:
        verdict = JourneyMoneyVerdict(
          words: text.moneyVerdictEnough,
          tone: JourneyMoneyVerdictTone.good,
          icon: LucideIcons.check,
        );
      case MoneyCoverageVerdict.coveredIfPledges:
        verdict = JourneyMoneyVerdict(
          words: text.moneyVerdictIfPledges,
          tone: JourneyMoneyVerdictTone.conditional,
          icon: LucideIcons.clock,
        );
      case MoneyCoverageVerdict.short:
        verdict = JourneyMoneyVerdict(
          words: text.moneyVerdictShort(gender),
          tone: JourneyMoneyVerdictTone.danger,
          icon: LucideIcons.x,
          amount: moneyValue(coverage.shortfall?.amount),
        );
    }
  }
  final (parts, columns) = _budgetBar(context, summary);
  return JourneyMoneyHero(
    key: key ?? const ValueKey('money-summary-hero'),
    title: owner
        ? text.moneyOwedByWedding(gender)
        : text.moneyOwedByWeddingOn(_ownerName(context)),
    figure: owed,
    words: words,
    currency: summary.currency,
    verdict: verdict,
    parts: parts,
    columns: columns,
    corner: corner,
    hidden: hidden,
    onTap: tap,
    tapHint: tap == null || tap != onTap ? null : text.moneyHowCounted,
  );
}

/// MODEL §5, the home's and the summary's bar.
(List<JourneyMoneyPart>, List<JourneyMoneyColumn>) _budgetBar(
  BuildContext context,
  MoneySummary summary,
) {
  final text = context.text;
  final prep = moneyPrepBudget(summary);
  final paid = summary.weddingPaid;
  if (prep == null || prep <= 0) {
    final agreed = summary.weddingAgreed;
    return (
      [
        JourneyMoneyPart(paid, JourneyMoneyTone.paid),
        JourneyMoneyPart(agreed - paid, JourneyMoneyTone.owed),
      ],
      [
        JourneyMoneyColumn(
          label: text.moneyColumnPaid,
          value: paid,
          dot: JourneyMoneyTone.paid,
          optional: true,
        ),
        JourneyMoneyColumn(
          label: context.journeyProfile.readerIsOwner
              ? text.moneyColumnAgreed(context.gender)
              : text.moneyColumnAgreedPlain,
          value: agreed,
        ),
      ],
    );
  }
  final expected = moneyPrepExpected(summary);
  final free = summary.expected?.prepLeft == null
      ? prep - expected
      : moneyValue(summary.expected!.prepLeft);
  final over = free < 0;
  // What the items still cost by the current plan, agreed or estimated
  // (D199): the overview's one figure for it; the items hero splits it.
  final leftToPay = expected - paid;
  return (
    over
        ? [JourneyMoneyPart(prep, JourneyMoneyTone.over)]
        : [
            JourneyMoneyPart(paid, JourneyMoneyTone.paid),
            JourneyMoneyPart(leftToPay, JourneyMoneyTone.owed),
            JourneyMoneyPart(free, JourneyMoneyTone.track),
          ],
    // MODEL §5, D199: every coloured part is named under it, at most four
    // short columns, so none is cut at 320 with large text. The bar named
    // two of its parts, and half of a budget read as nothing.
    [
      JourneyMoneyColumn(
        label: text.moneyColumnPaid,
        value: paid,
        dot: JourneyMoneyTone.paid,
        optional: true,
      ),
      if (over)
        JourneyMoneyColumn(
          label: text.moneyColumnOver,
          value: -free,
          dot: JourneyMoneyTone.over,
          danger: true,
        )
      else ...[
        JourneyMoneyColumn(
          label: text.moneyColumnLeftToPay,
          value: leftToPay,
          dot: JourneyMoneyTone.owed,
          optional: true,
        ),
        JourneyMoneyColumn(
          label: text.moneyColumnFree,
          value: free,
          dot: JourneyMoneyTone.track,
          optional: true,
        ),
      ],
      JourneyMoneyColumn(label: text.moneyColumnBudget, value: prep),
    ],
  );
}

/// The payments hero (EXPERIENCE §3.0, MODEL §5): what is on the owner up
/// to the wedding (its saffron dot: it IS that part of the bar), what is
/// overdue beside it, and the bar of his own scope: what he paid, up to the
/// wedding, after it. «على غيرك» is a column without a dot, out of the bar.
JourneyMoneyHero moneyPaymentsHero(
  BuildContext context,
  MoneySummary summary, {
  required bool hidden,
  Key? key,
}) {
  final text = context.text;
  final gender = context.gender;
  final owner = context.journeyProfile.readerIsOwner;
  final outstanding = summary.outstanding;
  // «دفعت أنت», as «من أين» says it (MODEL R1, V2-5): a cancelled
  // agreement's payments with it.
  final paid =
      moneyValue(summary.costs.paidByOwner) +
      moneyValue(summary.costs.paidOnCancelled);
  final owed = moneyOwedByWedding(summary);
  final after = outstanding?.ownerAfterWedding == null
      ? null
      : moneyValue(outstanding!.ownerAfterWedding);
  final others = outstanding == null ? null : moneyValue(outstanding.others);
  final late = moneyOwnerOverdue(summary);
  return JourneyMoneyHero(
    key: key ?? const ValueKey('money-payments-hero'),
    title: owner
        ? text.moneyOwedByWedding(gender)
        : text.moneyOwedByWeddingOn(_ownerName(context)),
    titleDot: JourneyMoneyTone.owed,
    figure: owed,
    currency: summary.currency,
    verdict: late > 0
        ? JourneyMoneyVerdict(
            words: text.moneyVerdictLate,
            tone: JourneyMoneyVerdictTone.danger,
            icon: LucideIcons.alertCircle,
            amount: late,
          )
        : null,
    parts: [
      JourneyMoneyPart(paid, JourneyMoneyTone.paid),
      JourneyMoneyPart(owed, JourneyMoneyTone.owed),
      JourneyMoneyPart(after ?? 0, JourneyMoneyTone.free),
    ],
    columns: [
      JourneyMoneyColumn(
        label: owner
            ? text.moneyColumnPaidByYou(gender)
            : text.moneyColumnPaidBy(_ownerName(context)),
        value: paid,
        dot: JourneyMoneyTone.paid,
        optional: true,
      ),
      JourneyMoneyColumn(
        label: text.moneyColumnAfterWedding,
        value: after,
        dot: JourneyMoneyTone.free,
        optional: true,
      ),
      JourneyMoneyColumn(
        label: owner
            ? text.moneyColumnOnOthers(gender)
            : text.moneyColumnOnOthersOf(_ownerName(context)),
        value: others,
        optional: true,
      ),
    ],
    hidden: hidden,
  );
}

/// The items hero (EXPERIENCE §3.3, MODEL §5): the prep budget and how the
/// expected cost stands against it; the bar fills paid, agreed not paid and
/// estimates left up to the budget, what is past it a red tail and what is
/// left of it a grey track. «عدّلها» in its corner.
JourneyMoneyHero moneyItemsHero(
  BuildContext context,
  MoneySummary summary, {
  required bool hidden,
  Widget? corner,
  Key? key,
}) {
  final text = context.text;
  final prep = moneyPrepBudget(summary);
  final expected = summary.expected;
  final paid = summary.weddingPaid;
  final agreed = expected == null
      ? summary.weddingAgreed
      : moneyValue(expected.wedding.agreed);
  final unpaid = agreed - paid < 0 ? 0 : agreed - paid;
  final estimates = expected == null
      ? null
      : moneyValue(expected.wedding.estimateLeft);
  final columns = [
    JourneyMoneyColumn(
      label: text.moneyColumnPaid,
      value: paid,
      dot: JourneyMoneyTone.paid,
      optional: true,
    ),
    JourneyMoneyColumn(
      label: text.moneyColumnUnpaid,
      value: unpaid,
      dot: JourneyMoneyTone.owed,
      optional: true,
    ),
    JourneyMoneyColumn(
      label: text.moneyColumnEstimates,
      value: estimates,
      dot: JourneyMoneyTone.free,
      optional: true,
    ),
  ];
  if (prep == null) {
    return JourneyMoneyHero(
      key: key ?? const ValueKey('money-items-hero'),
      title: text.moneyPrepBudget,
      words: summary.budget.total == null
          ? text.moneyNoBudgetRow(context.gender)
          : text.moneyPrepUnknown,
      wordsColor: AarastV3Color.textMuted,
      currency: summary.currency,
      parts: [
        JourneyMoneyPart(paid, JourneyMoneyTone.paid),
        JourneyMoneyPart(unpaid, JourneyMoneyTone.owed),
        JourneyMoneyPart(estimates ?? 0, JourneyMoneyTone.free),
      ],
      columns: columns,
      corner: corner,
      hidden: hidden,
    );
  }
  final total = paid + unpaid + (estimates ?? 0);
  final left = expected?.prepLeft == null
      ? prep - total
      : moneyValue(expected!.prepLeft);
  var room = prep;
  num take(num value) {
    final taken = value < room ? value : room;
    room -= taken;
    return taken < 0 ? 0 : taken;
  }

  final inPaid = take(paid);
  final inUnpaid = take(unpaid);
  final inEstimates = take(estimates ?? 0);
  return JourneyMoneyHero(
    key: key ?? const ValueKey('money-items-hero'),
    title: text.moneyPrepBudget,
    figure: prep,
    currency: summary.currency,
    verdict: left < 0
        ? JourneyMoneyVerdict(
            words: text.moneyVerdictOverBudget,
            tone: JourneyMoneyVerdictTone.danger,
            icon: LucideIcons.alertTriangle,
            amount: -left,
            joined: true,
          )
        : left == 0
        // D188: at the budget exactly, its own words, not «بـ0».
        ? JourneyMoneyVerdict(
            words: text.moneyVerdictAtBudget,
            tone: JourneyMoneyVerdictTone.good,
            icon: LucideIcons.check,
          )
        : JourneyMoneyVerdict(
            words: text.moneyVerdictUnderBudget,
            tone: JourneyMoneyVerdictTone.good,
            icon: LucideIcons.check,
            amount: left,
            joined: true,
          ),
    parts: [
      JourneyMoneyPart(inPaid, JourneyMoneyTone.paid),
      JourneyMoneyPart(inUnpaid, JourneyMoneyTone.owed),
      JourneyMoneyPart(inEstimates, JourneyMoneyTone.free),
      if (left < 0)
        JourneyMoneyPart(-left, JourneyMoneyTone.over)
      else
        JourneyMoneyPart(left, JourneyMoneyTone.track),
    ],
    columns: columns,
    corner: corner,
    hidden: hidden,
  );
}

/// Q5 (أ), D184 (1): what of the wedding items' cost the family and others
/// pay, by the payers' groups the server sends; null when none.
num? moneyPrepOnOthers(MoneySummary summary) {
  final others = summary.payers
      .where((group) => !group.ownerMoney)
      .fold<num>(0, (sum, group) => sum + moneyValue(group.agreed));
  return others > 0 ? others : null;
}
