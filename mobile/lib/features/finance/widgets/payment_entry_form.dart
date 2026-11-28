import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/forms/aarast_form_draft_binding.dart';
import '../../../core/forms/aarast_form_draft_store.dart';
import '../../../core/network/api_client.dart';
import '../../../core/offline/offline_sync_service.dart';
import '../../../core/utils/amount_words.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/utils/currency_label.dart';
import '../../../core/utils/money_formatters.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/routing/pop_or_go.dart';
import '../data/cost_receipts_api.dart';
import '../models/money_payer_words.dart';
import '../models/wedding_cost.dart';
import '../providers/finance_provider.dart';
import 'money_widgets.dart' show shownMoney;
import 'money_input_formatter.dart';
import 'receipt_flows.dart';

/// What the person filled in: [amount] is null when the amount is fixed
/// (paying a scheduled payment).
typedef PaymentEntry = ({
  String? amount,
  DateTime paidAt,
  String method,
  String note,
});

/// c06 «تسجيل دفعة»: how much (or the fixed scheduled amount), when, how,
/// a note, and the receipt photo saved with the payment. «من وين» is not
/// asked (a payment stores no funding source), nor «خاصة بي» (privacy
/// belongs to the agreement), nor another currency (the plan has one).
class PaymentEntryForm extends StatefulWidget {
  const PaymentEntryForm({
    required this.cost,
    required this.currency,
    required this.draftScope,
    required this.onSave,
    this.dueAmount,
    this.dueLine,
    this.dateActions = const [],
    super.key,
  });

  final WeddingCost cost;
  final String currency;
  final String draftScope;

  /// D106: what a date asks for. The amount starts at it and may be less
  /// (the date is lowered by it) or more (the date is paid, the rest goes
  /// on the agreement). Null lets the person type any amount.
  final Object? dueAmount;

  /// Under the amount: «المتفق في موعد 10 سبتمبر».
  final String? dueLine;

  /// The date's own actions under it (a new day, its reminder).
  final List<Widget> dateActions;

  /// Saves the payment; null when it was not saved.
  final Future<CostPayment?> Function(PaymentEntry entry) onSave;

  @override
  State<PaymentEntryForm> createState() => _PaymentEntryFormState();
}

class _PaymentEntryFormState extends State<PaymentEntryForm> {
  static const _methods = ['نقدًا', 'تحويل'];

  final _amountController = TextEditingController();
  final _methodController = TextEditingController();
  final _noteController = TextEditingController();
  DateTime _paidAt = DateUtils.dateOnly(appNow());
  String? _amountError;
  XFile? _receipt;
  AarastFormDraftBinding? _draft;

  num get _remaining => moneyValue(widget.cost.remainingAmount);
  num? get _due =>
      widget.dueAmount == null ? null : moneyValue(widget.dueAmount);

  @override
  void initState() {
    super.initState();
    // «أخفِ المبالغ»: the field is not filled with a hidden figure; its
    // chip fills it when tapped.
    final hidden = context.read<FinanceProvider?>()?.amountsHidden ?? false;
    if (_due case final due? when !hidden) {
      _amountController.text = formatMoneyInputValue(due.round());
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _configureDraft();
    });
  }

  @override
  void dispose() {
    _draft?.dispose();
    _amountController.dispose();
    _methodController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _configureDraft() {
    _draft = AarastFormDraftBinding(
      store: context.read<AarastFormDraftStore?>(),
      scope: widget.draftScope,
      fields: {
        'amount': _amountController,
        'method': _methodController,
        'note': _noteController,
      },
      readExtras: () => {'paidAt': _paidAt.toIso8601String()},
      restoreExtras: (data) {
        if (!mounted) return;
        final restored = DateTime.tryParse(data['paidAt']?.toString() ?? '');
        if (restored != null) setState(() => _paidAt = restored);
      },
      onStatusChanged: () {
        if (mounted) setState(() {});
      },
    );
    unawaited(_draft!.restore());
  }

  /// G17: the figures the form says follow «أخفِ المبالغ»; the field the
  /// user types in stays as typed.
  String _plain(num value) => shownMoney(
    context,
    // Critique م1: «باقي 1.3 مليون» refused the 1,300,000 typed from it; the
    // form says the amount it checks against, whole.
    fullMoneyParts(value, currencyCode: widget.currency).plainText,
  );

  int? get _typedAmount =>
      int.tryParse(_amountController.text.replaceAll(',', '').trim());

  /// RA-MO-52: the field holds whole riyals. A date or a rest that has
  /// fractions (an older or imported agreement) is paid exactly when its
  /// rounded figure is left as it is.
  ({num value, String text})? get _amount {
    final typed = _typedAmount;
    if (typed == null) return null;
    for (final exact in [widget.dueAmount, widget.cost.remainingAmount]) {
      if (exact == null) continue;
      final value = moneyValue(exact);
      if (value != typed && value.round() == typed) {
        return (value: value, text: exact.toString().trim());
      }
    }
    return (value: typed, text: '$typed');
  }

  String? _validate() {
    final amount = _amount?.value;
    if (amount == null || amount <= 0) {
      return context.say('اكتب كم دفعت', 'اكتبي كم دفعتِ');
    }
    if (amount > _remaining) {
      final cost = widget.cost;
      return 'أكثر من المتبقي ${restOnWhom(cost.payer, cost.payerName, context.journeyProfile)} (${_plain(_remaining)})';
    }
    return null;
  }

  Future<void> _pickDate() async {
    releaseFieldFocus();
    final now = appNow();
    final picked = await showDatePicker(
      context: context,
      initialDate: _paidAt,
      firstDate: DateTime(now.year - 10),
      lastDate: DateUtils.dateOnly(now),
      locale: const Locale('ar'),
    );
    if (picked != null && mounted) {
      setState(() => _paidAt = picked);
      _draft?.changed();
    }
  }

  String _dateLabel() {
    final today = DateUtils.dateOnly(appNow());
    final days = today.difference(DateUtils.dateOnly(_paidAt)).inDays;
    if (days == 0) return 'اليوم';
    if (days == 1) return 'أمس';
    return formatArabicWeekdayDayMonth(_paidAt);
  }

  Future<void> _pickReceipt() async {
    final file = await pickReceiptImage(context);
    if (file != null && mounted) setState(() => _receipt = file);
  }

  bool _saving = false;

  Future<void> _save() async {
    // D86: two quick taps are one payment.
    if (_saving) return;
    final error = _validate();
    setState(() => _amountError = error);
    if (error != null) return;
    _saving = true;
    try {
      await _saveOnce();
    } finally {
      _saving = false;
    }
  }

  Future<void> _saveOnce() async {
    final payment = await widget.onSave((
      amount: _amount!.text,
      paidAt: _paidAt,
      method: _methodController.text.trim(),
      note: _noteController.text.trim(),
    ));
    if (!mounted) return;
    if (payment == null) {
      // What was typed stays, so trying again costs nothing.
      AarastToast.showError(
        context,
        context.read<FinanceProvider?>()?.errorMessage ??
            context.say(
              'لم تُحفظ الدفعة. أعد المحاولة.',
              'لم تُحفظ الدفعة. أعيدي المحاولة.',
            ),
      );
      return;
    }
    await _draft?.clear();
    if (!mounted) return;
    final receipt = _receipt;
    if (receipt != null) await _saveReceipt(receipt, payment);
    if (mounted) {
      context.popOrGo(AppRouter.money(widget.cost.weddingPlanId), true);
    }
  }

  /// The receipt goes with the saved payment. A payment still waiting for
  /// the connection has no server id yet, so its receipt is added later.
  Future<void> _saveReceipt(XFile file, CostPayment payment) async {
    if (payment.id.startsWith('local-')) {
      AarastToast.showInfo(
        context,
        // One wording for both readers: nothing in it is addressed to a
        // person, so say() only promised a difference that is not there.
        'حُفظت الدفعة في جوالك. يُضاف الإيصال من تفاصيلها حين يعود الاتصال.',
      );
      return;
    }
    final CostReceiptsApi api;
    try {
      api = CostReceiptsApi(
        context.read<ApiClient>(),
        offline: context.read<OfflineSyncService?>(),
      );
    } on ProviderNotFoundException {
      return;
    }
    await saveReceiptImage(
      context,
      api,
      file,
      costId: widget.cost.id,
      costPaymentId: payment.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final submitting = context.select<FinanceProvider?, bool>(
      (provider) => provider?.isSubmitting ?? false,
    );
    final typed = _amount?.value;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: AarastV3Density.pageInsets,
            children: [
              if (_due case final due?) ...[
                JourneyTextField(
                  key: const Key('cost-payment-amount'),
                  label: context.say('كم دفعت؟', 'كم دفعتِ؟'),
                  controller: _amountController,
                  large: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [MoneyInputFormatter()],
                  textInputAction: TextInputAction.done,
                  suffix: currencyLabelAr(widget.currency),
                  errorText: _amountError,
                  // D106: what this amount does to the date.
                  helper: typed == null || typed <= 0 || typed > _remaining
                      ? null
                      : typed < due
                      ? 'تُسجَّل جزءًا من الموعد، ويبقى عليه ${_plain(due - typed)} في اليوم نفسه'
                      : typed == due
                      ? 'يُدفع الموعد كاملًا'
                      : 'يُدفع الموعد كاملًا، و${_plain(typed - due)} زيادة تُحسب من المتبقي على الاتفاق',
                  onChanged: (_) => setState(() => _amountError = null),
                ),
                const SizedBox(height: AarastV3Space.x2),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    JourneyChip(
                      key: const ValueKey('payment-amount-due'),
                      label: 'المتفق · ${_plain(due)}',
                      selected: typed == due.round(),
                      onTap: () {
                        _amountController.text = formatMoneyInputValue(
                          due.round(),
                        );
                        setState(() => _amountError = null);
                        _draft?.changed();
                      },
                    ),
                    if (_remaining > due)
                      JourneyChip(
                        key: const ValueKey('payment-amount-remaining'),
                        label: 'المتبقي كاملًا · ${_plain(_remaining)}',
                        selected: typed == _remaining.round(),
                        onTap: () {
                          _amountController.text = formatMoneyInputValue(
                            _remaining.round(),
                          );
                          setState(() => _amountError = null);
                          _draft?.changed();
                        },
                      ),
                  ],
                ),
                if (widget.dueLine case final line?)
                  Padding(
                    padding: const EdgeInsets.only(top: AarastV3Space.x2),
                    child: Text(
                      line,
                      style: JourneyType.of(
                        JourneyType.small,
                        color: AarastV3Color.textMuted,
                      ),
                    ),
                  ),
                if (widget.dateActions.isNotEmpty)
                  Wrap(spacing: AarastV3Space.x1, children: widget.dateActions),
              ] else ...[
                JourneyTextField(
                  key: const Key('cost-payment-amount'),
                  label: 'المبلغ',
                  controller: _amountController,
                  large: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [MoneyInputFormatter()],
                  textInputAction: TextInputAction.done,
                  suffix: currencyLabelAr(widget.currency),
                  errorText: _amountError,
                  helper: typed == null || typed <= 0
                      ? null
                      : amountInWords(
                          typed.round(),
                          currency: currencyLabelAr(widget.currency),
                        ),
                  onChanged: (_) => setState(() => _amountError = null),
                ),
                const SizedBox(height: AarastV3Space.x2),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    JourneyChip(
                      key: const ValueKey('payment-amount-remaining'),
                      label: 'المتبقي كاملًا · ${_plain(_remaining)}',
                      selected: typed == _remaining.round(),
                      onTap: () {
                        _amountController.text = formatMoneyInputValue(
                          _remaining.round(),
                        );
                        setState(() => _amountError = null);
                        _draft?.changed();
                      },
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AarastV3Space.x4),
              JourneyPickerField(
                key: const ValueKey('payment-paid-at'),
                label: 'متى',
                value: _dateLabel(),
                icon: LucideIcons.calendarDays,
                onTap: _pickDate,
              ),
              const SizedBox(height: AarastV3Space.x4),
              Text(
                context.say('كيف دفعت؟', 'كيف دفعتِ؟'),
                style: JourneyType.of(
                  JourneyType.small,
                  weight: JourneyType.bold,
                  color: AarastV3Color.textMuted,
                ),
              ),
              const SizedBox(height: AarastV3Space.x2),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final method in _methods)
                    JourneyChip(
                      label: method,
                      selected: _methodController.text.trim() == method,
                      onTap: () {
                        final again = _methodController.text.trim() == method;
                        _methodController.text = again ? '' : method;
                        setState(() {});
                        _draft?.changed();
                      },
                    ),
                ],
              ),
              const SizedBox(height: AarastV3Space.x4),
              JourneyTextField(
                key: const ValueKey('payment-note'),
                label: 'ملاحظة',
                hint: 'مثلًا: العربون',
                controller: _noteController,
                maxLength: 1000,
              ),
              const SizedBox(height: AarastV3Space.x2),
              _ReceiptPick(
                file: _receipt,
                onPick: _pickReceipt,
                onClear: () => setState(() => _receipt = null),
              ),
              if (_draft != null) ...[
                const SizedBox(height: AarastV3Space.x2),
                AarastV3DraftStatusLine(status: _draft!.status),
              ],
            ],
          ),
        ),
        Padding(
          padding: AarastV3Density.actionInsets,
          child: JourneyButton(
            key: const ValueKey('payment-save'),
            label: 'حفظ الدفعة',
            expand: true,
            large: true,
            loading: submitting,
            onPressed: submitting ? null : _save,
          ),
        ),
      ],
    );
  }
}

class _ReceiptPick extends StatelessWidget {
  const _ReceiptPick({
    required this.file,
    required this.onPick,
    required this.onClear,
  });

  final XFile? file;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    if (file == null) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: JourneyTextAction(
          key: const ValueKey('payment-receipt-pick'),
          label: context.say('صوّر الإيصال', 'صوّري الإيصال'),
          icon: LucideIcons.camera,
          color: context.accent.primary,
          onPressed: onPick,
        ),
      );
    }
    return Row(
      children: [
        const Icon(LucideIcons.checkCircle2, color: AarastV3Color.mint),
        const SizedBox(width: AarastV3Space.x2),
        Expanded(
          child: Text(
            'الإيصال جاهز، يُحفظ مع الدفعة',
            style: JourneyType.of(JourneyType.body, weight: JourneyType.bold),
          ),
        ),
        JourneyTextAction(
          label: context.say('أزله', 'أزيليه'),
          color: AarastV3Color.danger,
          onPressed: onClear,
        ),
      ],
    );
  }
}
