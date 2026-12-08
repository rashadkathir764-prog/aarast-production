import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/routing/pop_or_go.dart';
import '../../../core/utils/amount_words.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/utils/currency_label.dart';
import '../../../core/utils/money_formatters.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../../finance/finance_api.dart'
    show FinanceProvider, FundingProvider, moneyValue;

/// y08: the mahr is complete. Shown once per phone, from the home, when the
/// owner's mahr card leaves it («نخفي بطاقة المهر من الرئيسية، وتلقاها في
/// المال»). The groom reads what he handed over, the bride what she received;
/// each row is a payment (or a received part) by its note, else its day.
class MahrMomentScreen extends StatefulWidget {
  const MahrMomentScreen({required this.weddingPlanId, super.key});

  final String weddingPlanId;

  @override
  State<MahrMomentScreen> createState() => _MahrMomentScreenState();
}

class _MahrMomentScreenState extends State<MahrMomentScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final finance = context.read<FinanceProvider?>();
      final cost = finance == null ? null : _mahrCostId(finance);
      if (cost != null) finance!.loadCostDetails(cost);
      final funding = context.read<FundingProvider?>();
      if (funding != null &&
          funding.loadedPlanId != widget.weddingPlanId &&
          !funding.isLoading) {
        funding.load(widget.weddingPlanId);
      }
    });
  }

  String? _mahrCostId(FinanceProvider finance) {
    if (finance.loadedPlanId != widget.weddingPlanId) return null;
    final item = finance.categories.where((item) => item.isMahr).firstOrNull;
    if (item == null) return null;
    return finance.costs
        .where((cost) => cost.budgetCategoryId == item.id && !cost.isCancelled)
        .firstOrNull
        ?.id;
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider?>();
    final mahr = finance?.loadedPlanId == widget.weddingPlanId
        ? finance!.summary.mahr
        : null;
    // The bride receives her mahr (her plan's funding); the groom pays it.
    final receives = mahr?.side.name == 'receives';
    final total = moneyValue(mahr?.total ?? '0');
    final currency = finance?.summary.currency;
    String shown(Object? amount) {
      final text = _amount(moneyValue(amount), currency);
      return finance?.shownAmount(text) ?? text;
    }

    final rows = <(IconData, String, String)>[];
    if (receives) {
      final funding = context.watch<FundingProvider?>();
      if (funding?.loadedPlanId == widget.weddingPlanId) {
        for (final source in funding!.sources) {
          if (!source.isMahr || source.isPledged) continue;
          rows.add((
            LucideIcons.checkCircle,
            _name(source.note, source.receivedAt),
            shown(source.amount),
          ));
        }
      }
    } else if (finance != null) {
      final costId = _mahrCostId(finance);
      if (costId != null) {
        final payments = finance
            .paymentsForCost(costId)
            .where(
              (payment) =>
                  payment.entryType == 'PAYMENT' &&
                  payment.reversedById == null,
            );
        for (final payment
            in payments.toList()
              ..sort((a, b) => a.paidAt.compareTo(b.paidAt))) {
          rows.add((
            LucideIcons.checkCircle,
            _name(payment.note, payment.paidAt),
            shown(payment.amount),
          ));
        }
      }
    }

    return AarastScreenFrame(
      backgroundColor: context.accent.primary,
      child: JourneyMoment(
        eyebrow: receives ? 'الاتفاق مع العريس' : 'الاتفاق مع أهل العروس',
        title: receives ? 'استلمتِ المهر كاملًا' : 'سلّمت المهر كاملًا',
        subtitle: [
          if (total > 0 && finance?.amountsHidden != true)
            '${_inWords(total.round(), currency)}، وصلت كلها.',
          'اكتمل هذا الجزء من عرسك، ألف مبروك.',
        ].join('\n'),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (rows.isNotEmpty) JourneyGlassRows(rows: rows),
            const SizedBox(height: AarastV3Space.x4),
            Text(
              context.say(
                'نخفي بطاقة المهر من الرئيسية، وتجدها في المال.',
                'نخفي بطاقة المهر من الرئيسية، وتجدينها في المال.',
              ),
              textAlign: TextAlign.center,
              style: JourneyType.of(
                JourneyType.small,
                color: context.accent.onPrimaryMuted,
              ),
            ),
          ],
        ),
        action: 'حسنًا',
        onAction: () => context.popOrGo(
          AppRouter.weddingPlanDashboard(widget.weddingPlanId),
        ),
      ),
    );
  }
}

/// «عند الاتفاق» from the payment's note, else its day «15 نوفمبر».
String _name(String? note, DateTime? day) {
  final text = note?.trim() ?? '';
  if (text.isNotEmpty) return text;
  return day == null ? 'دفعة' : formatArabicDayMonth(day);
}

/// The currency as the sentence says it: «ثلاثة ملايين ريال» for either
/// riyal (D195), «… دولار» for a plan in dollars, never «ريال» for dollars.
String _inWords(int amount, String? currency) {
  final code = currencyCodeFromDisplayInput(currency);
  return code == 'USD'
      ? amountInWords(amount, currency: currencyLabelAr(code))
      : amountInWords(amount);
}

/// «2,000,000 ر.ي», whole and in the plan's currency, as every amount is
/// written (D173); the y08 PNG's bare figure came before it.
String _amount(num value, String? currency) => fullMoneyParts(
  value.round(),
  currencyCode: currencyCodeFromDisplayInput(currency),
).plainText;
