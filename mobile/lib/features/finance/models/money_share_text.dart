import '../../../core/l10n/aarast_text.dart';
import '../../../core/utils/money_formatters.dart';
import 'money_summary.dart';
import 'wedding_cost.dart' show moneyValue;

/// A budget summary to send on WhatsApp (V1 checklist 4.16): only what the
/// sender sees on the money screen, never the funding sources or loans
/// (the owner's private money, 4.3; the bride's mahr is one of them). With
/// [hideAmounts] it shares shares of the budget instead of figures.
///
/// D59, D114: the budget lines are the budget's own figures (the groom's
/// mahr with them only when he counts it inside), the groom's mahr is its
/// own line, saying where it stands, and never one of the
/// biggest items, and what someone other than the plan's owner paid is said
/// as such. D105: the cost and what is left of the budget are by the
/// expected cost, as the tab says them. In the app's voice (RA-MO-42).
/// Every figure is the server's.
String moneyShareText(
  MoneySummary summary, {
  required String planTitle,
  required bool hideAmounts,
  bool bridePlan = false,
}) {
  final currency = summary.currency;
  final budget = summary.budget;
  String money(Object? value) =>
      // D173: a summary sent to others writes every amount whole.
      fullMoneyParts(moneyValue(value), currencyCode: currency).plainText;
  final total = summary.hasBudget ? moneyValue(budget.total) : 0;
  final committed = moneyValue(budget.confirmedCost);
  final paid = moneyValue(budget.paid);
  // D114: the groom's budget may hold his mahr; its figures then do.
  final inside = budget.includesMahr;
  // D105: the wedding's cost is what is expected of its items (agreements,
  // and the estimates they have not settled), as «البنود» says it; a
  // server before D105 sends only the agreements.
  final expected = summary.expected == null
      ? committed
      : moneyValue(summary.expected!.wedding.expected) +
            (inside ? moneyValue(summary.expected!.mahr.expected) : 0);
  final costWords = inside
      ? 'التكلفة المتوقعة مع المهر'
      : 'تكلفة العرس المتوقعة';
  // D170, D199-4: what is left is `prepLeft`, as the money tab says it; it
  // is not known while the mahr is inside the budget and not agreed, and
  // the summary says so rather than leaving the mahr out. A server before
  // D170 sends neither, and the budget's own remainder stands.
  final expectedLeft = summary.expected;
  final left = expectedLeft == null ? budget.remaining : expectedLeft.prepLeft;
  final leftUnknown = expectedLeft != null && left == null && inside;
  final owner = bridePlan ? 'العروس' : 'العريس';
  final lines = <String>['ملخص ميزانية «${planTitle.trim()}»', ''];

  if (hideAmounts) {
    if (total > 0) {
      lines.add(
        inside
            ? '• $costWords ${_percent(expected, total)}٪ من الميزانية'
            : '• التكلفة المتوقعة ${_percent(expected, total)}٪ من الميزانية',
      );
    }
    if (committed > 0) {
      lines.add('• دُفع ${_percent(paid, committed)}٪ من الاتفاقات');
    }
    lines.add('• عدد الاتفاقات: ${budget.count}');
  } else {
    if (summary.hasBudget) {
      lines.add(
        inside
            ? '• الميزانية: ${money(budget.total)}، فيها المهر'
            : '• الميزانية: ${money(budget.total)}',
      );
    }
    lines.add(
      total > 0
          ? '• $costWords: ${money(expected)} (${_percent(expected, total)}٪ من الميزانية)'
          : '• $costWords: ${money(expected)}',
    );
    if (expected != committed) {
      lines.add('• منها اتفاقات: ${money(committed)}');
    }
    lines.add('• المدفوع: ${money(budget.paid)}');
    if (moneyValue(budget.paidByOthers) > 0) {
      lines.add('• منه ما دفعه غير $owner: ${money(budget.paidByOthers)}');
    }
    lines.add('• المتبقي على الاتفاقات: ${money(budget.outstanding)}');
    if (summary.hasBudget && (left != null || leftUnknown)) {
      lines.add(
        left != null && moneyValue(left) < 0
            ? '• فوق الميزانية بـ ${money(-moneyValue(left))}'
            // Unknown: the money tab's own words (moneyPrepUnknown).
            : '• المتبقي من الميزانية: '
                  '${left == null ? aarastText.moneyPrepUnknown : money(left)}',
      );
    }
  }

  // The groom's mahr is a cost he shares like any other, on its own line;
  // the bride's is money coming to her, private like every source.
  final mahr = summary.mahr;
  if (mahr != null && mahr.side == MahrSide.pays) {
    final where = inside ? 'من الميزانية' : 'خارج الميزانية';
    lines.add(
      hideAmounts
          ? '• المهر ($where): سُلّم ${_percent(moneyValue(mahr.settled), moneyValue(mahr.total))}٪ منه'
          : '• المهر ($where): ${money(mahr.total)}، سُلّم منه ${money(mahr.settled)}',
    );
  }

  final biggest = [...summary.weddingCategories]
    ..removeWhere((category) => moneyValue(category.confirmedCost) <= 0)
    ..sort(
      (left, right) => moneyValue(
        right.confirmedCost,
      ).compareTo(moneyValue(left.confirmedCost)),
    );
  if (biggest.isNotEmpty) {
    lines
      ..add('')
      ..add('أكبر البنود:');
    for (final category in biggest.take(5)) {
      lines.add(
        hideAmounts
            ? '• ${category.name}'
            : '• ${category.name}: ${money(category.confirmedCost)} (دُفع ${money(category.paid)})',
      );
    }
  }
  final exceeded = summary.exceededCategories;
  if (exceeded.isNotEmpty) {
    lines
      ..add('')
      ..add(
        '⚠ فوق المخصص لها: ${exceeded.map((item) => item.name).join('، ')}',
      );
  }
  lines
    ..add('')
    ..add('— من تطبيق أعرست');
  return lines.join('\n');
}

int _percent(num part, num whole) =>
    whole <= 0 ? 0 : (part / whole * 100).round();
