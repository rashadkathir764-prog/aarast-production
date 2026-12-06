import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/forms/latin_digits_formatter.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/phone/phone_links.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/utils/currency_label.dart';
import '../../../core/utils/money_formatters.dart';
import '../../../core/utils/plan_day.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../../../core/widgets/release_field_focus.dart';
import '../data/provider_own_bookings.dart';
import '../providers/provider_own_bookings_provider.dart';
import '../screens/provider_own_booking_screen.dart';
import '../screens/provider_receipt_screen.dart';
import 'provider_own_words.dart';

/// «1,200,000 ر.ي».
String ownMoney(int amount) =>
    formatFullMoney(amount, currencyCode: defaultCurrencyCode);

/// D189: his own booking in the day sheet: who and when, the money (price,
/// received, left), the next payment, and what he does with it.
class ProviderOwnBookingCard extends StatelessWidget {
  const ProviderOwnBookingCard({required this.booking, super.key});

  final ProviderOwnBooking booking;

  @override
  Widget build(BuildContext context) {
    final text = aarastText;
    final price = booking.price;
    final remaining = booking.remaining;
    final dueDate = booking.nextDueDate;
    final dueLate = dueDate != null && dueDate.isBefore(sanaaToday());
    return JourneyBox(
      key: Key('own-booking-${booking.id}'),
      borderColor: AarastV3Color.line,
      borderWidth: AarastV3Space.hair,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const JourneyIconTile(
                icon: LucideIcons.calendarCheck,
                color: AarastV3Color.primary,
                soft: AarastV3Color.primarySoft,
              ),
              const SizedBox(width: AarastV3Space.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ownBookingTitle(booking),
                      style: JourneyType.of(
                        JourneyType.lead,
                        weight: JourneyType.bold,
                      ),
                    ),
                    const SizedBox(height: AarastV3Space.half),
                    Text(
                      ownBookingWhen(booking),
                      style: JourneyType.of(
                        JourneyType.small,
                        color: AarastV3Color.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              JourneyTag(
                label: text.ownBooked,
                color: AarastV3Color.primary,
                soft: AarastV3Color.primarySoft,
              ),
            ],
          ),
          if (price != null || booking.received > 0) ...[
            const SizedBox(height: AarastV3Space.x3),
            const Divider(
              height: AarastV3Space.hair,
              color: AarastV3Color.line,
            ),
            const SizedBox(height: AarastV3Space.x3),
            Row(
              children: [
                if (price != null)
                  _MoneyColumn(label: text.ownPrice, amount: price),
                _MoneyColumn(
                  label: text.ownReceived,
                  amount: booking.received,
                  color: AarastV3Color.mint,
                ),
                if (remaining != null)
                  _MoneyColumn(label: text.ownRemaining, amount: remaining),
              ],
            ),
            if (price != null && price > 0) ...[
              const SizedBox(height: AarastV3Space.x3),
              JourneyBar(
                value: (booking.received / price).clamp(0, 1).toDouble(),
                color: AarastV3Color.mint,
              ),
            ],
          ],
          if (booking.nextDueAmount != null) ...[
            const SizedBox(height: AarastV3Space.x3),
            JourneyNote(
              key: const Key('own-booking-next-due'),
              icon: LucideIcons.clock,
              color: dueLate ? AarastV3Color.danger : AarastV3Color.amber,
              soft: dueLate
                  ? AarastV3Color.dangerSoft
                  : AarastV3Color.amberSoft,
              text: [
                text.ownNextDueLine(ownMoney(booking.nextDueAmount!)),
                if (dueDate != null) formatArabicDayMonth(dueDate),
              ].join(' · '),
            ),
          ],
          if (booking.note != null && booking.note!.isNotEmpty) ...[
            const SizedBox(height: AarastV3Space.x2),
            Text(
              booking.note!,
              style: JourneyType.of(
                JourneyType.small,
                color: AarastV3Color.textMuted,
              ),
            ),
          ],
          const SizedBox(height: AarastV3Space.x4),
          Row(
            children: [
              Expanded(
                child: JourneyButton(
                  key: const Key('own-booking-pay'),
                  label: text.ownRecordPayment,
                  onPressed: () => _recordPayment(context),
                  background: AarastV3Color.primary,
                  expand: true,
                ),
              ),
              const SizedBox(width: AarastV3Space.x2),
              Expanded(
                child: JourneyButton.outline(
                  key: const Key('own-booking-receipt'),
                  label: text.ownMakeReceipt,
                  onPressed: () => _makeReceipt(context),
                  expand: true,
                ),
              ),
            ],
          ),
          if (whatsAppChatUri(booking.clientPhone) != null) ...[
            const SizedBox(height: AarastV3Space.x2),
            JourneyButton.outline(
              key: const Key('own-booking-whatsapp'),
              label: text.ownWhatsApp,
              icon: LucideIcons.messageCircle,
              onPressed: () => _whatsApp(context),
              expand: true,
            ),
          ],
          const SizedBox(height: AarastV3Space.x2),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              JourneyTextAction(
                key: const Key('own-booking-edit'),
                label: text.ownEdit,
                icon: LucideIcons.pencil,
                color: AarastV3Color.primary,
                onPressed: () => ProviderOwnBookingScreen.open(
                  context,
                  day: booking.eventDate,
                  booking: booking,
                ),
              ),
              const SizedBox(width: AarastV3Space.x6),
              JourneyTextAction(
                key: const Key('own-booking-cancel'),
                label: text.ownCancel,
                icon: LucideIcons.x,
                color: AarastV3Color.danger,
                onPressed: () => _cancel(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _recordPayment(BuildContext context) async {
    final own = context.read<ProviderOwnBookingsProvider>();
    final saved = await showJourneySheet<ProviderOwnBooking>(
      context: context,
      builder: (_) => ChangeNotifierProvider.value(
        value: own,
        child: _PaymentSheet(booking: booking),
      ),
    );
    if (saved == null || !context.mounted || saved.payments.isEmpty) return;
    // The receipt of the payment just written, ready to send.
    final latest = saved.payments.reduce(
      (a, b) => a.receiptNo >= b.receiptNo ? a : b,
    );
    await ProviderReceiptScreen.open(context, booking: saved, payment: latest);
  }

  Future<void> _makeReceipt(BuildContext context) async {
    final payments = booking.payments;
    if (payments.isEmpty) {
      AarastToast.showInfo(context, aarastText.ownNoPaymentYet);
      return;
    }
    if (payments.length == 1) {
      await ProviderReceiptScreen.open(
        context,
        booking: booking,
        payment: payments.single,
      );
      return;
    }
    final picked = await showJourneySheet<ProviderOwnPayment>(
      context: context,
      builder: (sheetContext) => JourneySheetBody(
        title: aarastText.ownPickReceipt,
        children: [
          JourneyList(
            children: [
              for (final payment in payments.reversed)
                JourneyListRow(
                  key: Key('own-receipt-${payment.id}'),
                  icon: LucideIcons.receipt,
                  color: AarastV3Color.primary,
                  soft: AarastV3Color.primarySoft,
                  title: ownMoney(payment.amount),
                  subtitle: aarastText.ownReceiptRow(
                    '${payment.receiptNo}',
                    formatArabicDayMonth(payment.paidOn),
                  ),
                  onTap: () => Navigator.of(sheetContext).pop(payment),
                ),
            ],
          ),
        ],
      ),
    );
    if (picked == null || !context.mounted) return;
    await ProviderReceiptScreen.open(
      context,
      booking: booking,
      payment: picked,
    );
  }

  Future<void> _whatsApp(BuildContext context) async {
    final uri = whatsAppChatUri(booking.clientPhone);
    if (uri == null) return;
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      AarastToast.showError(context, aarastText.ownSaveFailed);
    }
  }

  Future<void> _cancel(BuildContext context) async {
    final own = context.read<ProviderOwnBookingsProvider>();
    final sure = await showJourneySheet<bool>(
      context: context,
      builder: (sheetContext) => JourneySheetBody(
        title: aarastText.ownCancelTitle(booking.clientName),
        subtitle: aarastText.ownCancelBody,
        children: [
          JourneyButton(
            key: const Key('own-booking-cancel-confirm'),
            label: aarastText.ownCancelConfirm,
            background: AarastV3Color.danger,
            expand: true,
            large: true,
            onPressed: () => Navigator.of(sheetContext).pop(true),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    final done = await own.cancel(booking.id);
    if (!context.mounted) return;
    if (!done) {
      AarastToast.showError(
        context,
        own.errorMessage ?? aarastText.ownSaveFailed,
      );
    }
  }
}

class _MoneyColumn extends StatelessWidget {
  const _MoneyColumn({required this.label, required this.amount, this.color});

  final String label;
  final int amount;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: JourneyType.of(
              JourneyType.small,
              color: AarastV3Color.textMuted,
            ),
          ),
          const SizedBox(height: AarastV3Space.half),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formatMoneyNumber(amount),
              style: JourneyType.of(
                JourneyType.lead,
                weight: JourneyType.bold,
                color: color ?? AarastV3Color.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// «سجّل دفعة»: the amount and its day; returns the booking as saved.
class _PaymentSheet extends StatefulWidget {
  const _PaymentSheet({required this.booking});

  final ProviderOwnBooking booking;

  @override
  State<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<_PaymentSheet> {
  late final _amount = TextEditingController(
    text: widget.booking.nextDueAmount?.toString(),
  );
  DateTime _paidOn = sanaaToday();
  String? _amountError;

  String? _checkAmount() {
    final amount = typedWhole(_amount.text);
    final left = widget.booking.remaining;
    if (amount == null || amount <= 0) return aarastText.ownErrorAmount;
    if (left != null && amount > left) return aarastText.ownErrorOverPrice;
    return null;
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final own = context.watch<ProviderOwnBookingsProvider>();
    final text = aarastText;
    final left = widget.booking.remaining;
    return JourneySheetBody(
      title: text.ownPaymentTitle(widget.booking.clientName),
      subtitle: left == null ? null : text.ownPaymentLeft(ownMoney(left)),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            JourneyTextField(
              key: const Key('own-payment-amount'),
              controller: _amount,
              label: text.ownPaymentAmount,
              icon: LucideIcons.coins,
              suffix: currencyLabelAr(defaultCurrencyCode),
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.right,
              autofocus: true,
              inputFormatters: [
                const LatinDigitsFormatter(),
                LengthLimitingTextInputFormatter(12),
              ],
              errorText: _amountError,
              onChanged: (_) {
                if (_amountError != null) setState(() => _amountError = null);
              },
            ),
            const SizedBox(height: AarastV3Field.gap),
            JourneyPickerField(
              key: const Key('own-payment-day'),
              label: text.ownPaymentDay,
              icon: LucideIcons.calendar,
              value: formatArabicDayMonth(_paidOn),
              onTap: _pickDay,
            ),
            if (own.errorMessage != null) ...[
              const SizedBox(height: AarastV3Space.x3),
              JourneyNote(
                text: own.errorMessage!,
                icon: LucideIcons.alertCircle,
                color: AarastV3Color.danger,
                soft: AarastV3Color.dangerSoft,
              ),
            ],
            const SizedBox(height: AarastV3Space.x4),
            JourneyButton(
              key: const Key('own-payment-save'),
              label: text.ownPaymentSave,
              background: AarastV3Color.primary,
              expand: true,
              large: true,
              loading: own.isSubmitting,
              onPressed: own.isSubmitting ? null : _save,
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _pickDay() async {
    releaseFieldFocus();
    final today = sanaaToday();
    final picked = await showDatePicker(
      context: context,
      initialDate: _paidOn,
      firstDate: today.subtract(const Duration(days: 730)),
      lastDate: today,
      locale: const Locale('ar'),
    );
    if (picked == null || !mounted) return;
    setState(() => _paidOn = picked);
  }

  Future<void> _save() async {
    final error = _checkAmount();
    if (error != null) {
      setState(() => _amountError = error);
      return;
    }
    releaseFieldFocus();
    final saved = await context.read<ProviderOwnBookingsProvider>().addPayment(
      widget.booking.id,
      amount: typedWhole(_amount.text)!,
      paidOn: _paidOn,
    );
    if (!mounted || saved == null) return;
    Navigator.of(context).pop(saved);
  }
}
