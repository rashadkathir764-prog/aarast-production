part of 'money_overview_screen.dart';

// MODEL R8, Q11 (D184): «نفس المال أم مال آخر؟», the one card of «من أين»:
// a question that needs an answer, asked once. «نفس المال» makes the
// payment the owner's (it leaves «معك»); «مال آخر» is never asked again.
// The server answers for the money (C2); the phone reads it again.

class _SameMoneyQuestion extends StatefulWidget {
  const _SameMoneyQuestion({
    required this.planId,
    required this.suspect,
    required this.source,
    required this.cash,
    required this.currency,
    required this.onAnswered,
    super.key,
  });

  final String planId;
  final MoneyDuplicateSuspect suspect;

  /// The money received it may be, when the phone holds it.
  final FundingSource? source;
  final num cash;
  final String currency;
  final Future<void> Function() onAnswered;

  @override
  State<_SameMoneyQuestion> createState() => _SameMoneyQuestionState();
}

class _SameMoneyQuestionState extends State<_SameMoneyQuestion> {
  bool _busy = false;

  Future<void> _answer({required bool same}) async {
    setState(() => _busy = true);
    final provider = context.read<FinanceProvider>();
    final ok = await provider.answerSameMoney(
      planId: widget.planId,
      suspect: widget.suspect,
      same: same,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      AarastToast.showError(
        context,
        provider.errorMessage ??
            context.say(
              'لم يُحفظ الجواب. أعد المحاولة.',
              'لم يُحفظ الجواب. أعيدي المحاولة.',
            ),
      );
      return;
    }
    await widget.onAnswered();
  }

  @override
  Widget build(BuildContext context) {
    final text = context.text;
    final gender = context.gender;
    String money(Object? value) => _figure(context, value, widget.currency);
    final amount = moneyValue(widget.suspect.amount);
    final name =
        widget.source?.contributorName?.trim().isNotEmpty == true
        ? widget.source!.contributorName!.trim()
        : widget.source?.sourceName ?? '';
    // «يصير معك» if it is the same money: the phone's own figure, the
    // server's «معك» less this payment (MODEL R1, R8). The summary carries
    // no figure for it yet (`duplicateSuspects` holds the amount only); once
    // the server sends one, it is read here instead (C2). Review 2026-12-06.
    final after = widget.cash - amount < 0 ? 0 : widget.cash - amount;
    return JourneyBox(
      borderColor: AarastV3Color.saffron,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.alertTriangle,
                size: AarastV3Icon.md,
                color: AarastV3Color.amber,
              ),
              const SizedBox(width: AarastV3Space.x2),
              Expanded(
                child: Text(
                  text.moneySameMoneyTitle(name),
                  style: JourneyType.of(
                    JourneyType.lead,
                    weight: JourneyType.bold,
                    height: AarastV3Line.tight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AarastV3Space.x2),
          Text(
            text.moneySameMoneyBody(gender, money(amount)),
            style: JourneyType.of(
              JourneyType.body,
              height: AarastV3Line.reading,
            ),
          ),
          const SizedBox(height: AarastV3Space.x2),
          Text(
            text.moneySameMoneyIfSame(gender, money(after)),
            style: JourneyType.of(
              JourneyType.small,
              color: AarastV3Color.textMuted,
            ),
          ),
          const SizedBox(height: AarastV3Space.x3),
          Row(
            children: [
              Expanded(
                child: JourneyButton(
                  key: ValueKey(
                    'money-same-money-yes-${widget.suspect.paymentId}',
                  ),
                  label: text.moneySameMoneyYes,
                  onPressed: _busy ? null : () => _answer(same: true),
                ),
              ),
              const SizedBox(width: AarastV3Space.x3),
              Expanded(
                child: JourneyButton.outline(
                  key: ValueKey(
                    'money-same-money-no-${widget.suspect.paymentId}',
                  ),
                  label: text.moneySameMoneyNo,
                  onPressed: _busy ? null : () => _answer(same: false),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
