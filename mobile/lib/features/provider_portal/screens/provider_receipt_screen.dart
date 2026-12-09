import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/network/api_client.dart';
import '../../../core/phone/phone_links.dart';
import '../../../core/utils/amount_words.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/utils/currency_label.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../data/provider_own_bookings.dart';
import '../providers/provider_own_bookings_provider.dart';
import '../widgets/provider_own_booking_card.dart' show ownMoney;
import '../widgets/provider_own_words.dart';
import 'provider_receipt_settings_screen.dart';

/// D189: the receipt (سند قبض) of one payment of his own booking, headed
/// by his receipt settings, sent to the client as a WhatsApp message. The
/// app records what he received; it neither receives nor moves money.
class ProviderReceiptScreen extends StatefulWidget {
  const ProviderReceiptScreen({
    required this.booking,
    required this.payment,
    super.key,
  });

  final ProviderOwnBooking booking;
  final ProviderOwnPayment payment;

  static Future<void> open(
    BuildContext context, {
    required ProviderOwnBooking booking,
    required ProviderOwnPayment payment,
  }) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => ProviderReceiptScreen(booking: booking, payment: payment),
    ),
  );

  @override
  State<ProviderReceiptScreen> createState() => _ProviderReceiptScreenState();
}

class _ProviderReceiptScreenState extends State<ProviderReceiptScreen> {
  /// D189 (6): one removal however often it is resent.
  final _removeRequestId = ApiClient.newClientRequestId();

  @override
  void initState() {
    super.initState();
    final own = context.read<ProviderOwnBookingsProvider>();
    if (own.receipt == null) own.loadReceipt();
  }

  /// D189 (4): the receipt as it was issued; null for one issued before
  /// receipts were kept, read from the booking as it stands.
  ProviderOwnReceiptCopy? get _copy => widget.payment.receipt;

  /// What the client had paid after this payment: the live payments up to
  /// and with its number (a receipt issued before copies were kept).
  int get _paidByThen => [
    for (final payment in widget.booking.payments)
      if (payment.receiptNo <= widget.payment.receiptNo) payment.amount,
  ].fold(0, (sum, amount) => sum + amount);

  int? get _price => _copy == null ? widget.booking.price : _copy!.price;

  int? get _leftAfter {
    if (_copy case final copy?) return copy.remainingAfter;
    final price = widget.booking.price;
    if (price == null) return null;
    final left = price - _paidByThen;
    return left < 0 ? 0 : left;
  }

  String get _clientName => _copy?.clientName ?? widget.booking.clientName;

  String get _forLine => aarastText.ownReceiptForLine(
    ownOccasionWord(_copy?.occasion ?? widget.booking.occasion),
    formatArabicDate(_copy?.eventDate ?? widget.booking.eventDate),
  );

  String get _words => amountInWords(
    widget.payment.amount,
    currency: currencySpokenLabelAr(widget.payment.currency),
  );

  /// An amount in the currency the money came in (D195 (3)).
  String _money(int amount) => ownMoney(amount, widget.payment.currency);

  /// His header: as issued, or his settings now for an older receipt.
  ({
    String? business,
    String? phone,
    String? address,
    String? registration,
    String? footer,
  })
  _header(ProviderReceiptProfile? profile) => _copy == null
      ? (
          business: profile?.businessName,
          phone: profile?.phone,
          address: profile?.address,
          registration: profile?.registration,
          footer: profile?.footer,
        )
      : (
          business: _copy!.businessName,
          phone: _copy!.phone,
          address: _copy!.address,
          registration: _copy!.registration,
          footer: _copy!.footer,
        );

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProviderOwnBookingsProvider>().receipt;
    final receipt = _header(profile);
    final text = aarastText;
    final business = receipt.business;
    final contact = [?receipt.address, ?receipt.phone].join(' · ');
    final left = _leftAfter;
    final removed = widget.payment.deletedAt != null;
    final canSend = whatsAppChatUri(widget.booking.clientPhone) != null;
    return AarastScreenFrame(
      backgroundColor: AarastV3Color.canvas,
      bottomNavigationBar: AarastV3FormActionBar(
        key: const Key('own-receipt-send'),
        label: text.ownReceiptSend,
        icon: LucideIcons.send,
        onPressed: _send,
      ),
      child: ListView(
        padding: AarastV3Density.pageInsets,
        children: [
          JourneySubHeader(
            title: text.ownReceiptTitle,
            subtitle: _clientName,
            onBack: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(height: AarastV3Space.x3),
          JourneyBox(
            key: const Key('own-receipt-paper'),
            radius: AarastV3Radius.control,
            borderColor: AarastV3Color.line,
            borderWidth: AarastV3Space.hair,
            padding: const EdgeInsets.all(AarastV3Space.x5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (business != null)
                  Text(
                    business,
                    style: JourneyType.of(
                      JourneyType.pageTitle,
                      weight: JourneyType.bold,
                    ),
                  ),
                if (contact.isNotEmpty) ...[
                  const SizedBox(height: AarastV3Space.half),
                  Text(
                    contact,
                    style: JourneyType.of(
                      JourneyType.small,
                      color: AarastV3Color.textMuted,
                    ),
                  ),
                ],
                if (receipt.registration case final registration?) ...[
                  const SizedBox(height: AarastV3Space.half),
                  Text(
                    registration,
                    style: JourneyType.of(
                      JourneyType.small,
                      color: AarastV3Color.textMuted,
                    ),
                  ),
                ],
                const SizedBox(height: AarastV3Space.x3),
                Container(
                  height: AarastV3Space.half,
                  color: AarastV3Color.primary,
                ),
                const SizedBox(height: AarastV3Space.x3),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: Text(
                        text.ownReceiptTitle,
                        style: JourneyType.of(
                          JourneyType.hero,
                          weight: JourneyType.bold,
                          color: AarastV3Color.primary,
                        ),
                      ),
                    ),
                    Text(
                      '${text.ownReceiptNo('${widget.payment.receiptNo}')}'
                      ' · ${formatArabicDayMonth(widget.payment.paidOn)}'
                      ' ${widget.payment.paidOn.year}',
                      style: JourneyType.of(
                        JourneyType.small,
                        color: AarastV3Color.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AarastV3Space.x2),
                _line(text.ownReceiptFrom, _clientName),
                const SizedBox(height: AarastV3Space.x3),
                JourneyBox(
                  color: AarastV3Color.primarySoft,
                  radius: AarastV3Radius.control,
                  padding: const EdgeInsets.all(AarastV3Space.x3),
                  child: Column(
                    children: [
                      Text(
                        _money(widget.payment.amount),
                        key: const Key('own-receipt-amount'),
                        style: JourneyType.of(
                          JourneyType.count,
                          weight: JourneyType.bold,
                          color: AarastV3Color.primary,
                        ),
                      ),
                      const SizedBox(height: AarastV3Space.x1),
                      Text(
                        text.ownReceiptWords(_words),
                        textAlign: TextAlign.center,
                        style: JourneyType.of(JourneyType.small),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AarastV3Space.x2),
                _line(text.ownReceiptFor, _forLine),
                if (_price case final price?)
                  _line(text.ownFieldPrice, _money(price)),
                if (left != null)
                  _line(text.ownReceiptLeft, _money(left), strong: true),
                const SizedBox(height: AarastV3Space.x6),
                Row(
                  children: [
                    Expanded(child: _signature(text.ownReceiptReceiver)),
                    const SizedBox(width: AarastV3Space.x6),
                    Expanded(child: _signature(text.ownReceiptStamp)),
                  ],
                ),
                if (receipt.footer case final footer?) ...[
                  const SizedBox(height: AarastV3Space.x4),
                  Text(
                    footer,
                    textAlign: TextAlign.center,
                    style: JourneyType.of(
                      JourneyType.caption,
                      color: AarastV3Color.textFaint,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AarastV3Space.x3),
          if (!canSend)
            JourneyNote(text: text.ownReceiptNoPhone, icon: LucideIcons.phone),
          // Issued before receipts were kept as issued: what it shows is the
          // booking now, and he is told so rather than shown it as the copy.
          if (_copy == null) ...[
            JourneyNote(
              key: const Key('own-receipt-rebuilt'),
              text: text.ownReceiptRebuiltNote,
              icon: LucideIcons.history,
            ),
            const SizedBox(height: AarastV3Space.x2),
          ],
          if (removed) ...[
            JourneyNote(
              key: const Key('own-receipt-removed'),
              text: text.ownReceiptRemovedNote,
              icon: LucideIcons.trash2,
              color: AarastV3Color.danger,
              soft: AarastV3Color.dangerSoft,
            ),
            const SizedBox(height: AarastV3Space.x2),
          ],
          if (business == null || receipt.phone == null)
            Center(
              child: JourneyTextAction(
                key: const Key('own-receipt-setup'),
                label: text.ownReceiptSetup,
                icon: LucideIcons.settings,
                color: AarastV3Color.primary,
                onPressed: () => ProviderReceiptSettingsScreen.open(context),
              ),
            ),
          // A payment written by mistake leaves the money here; its number
          // stays spent so a sent receipt never names another payment.
          if (!removed)
            Center(
              child: JourneyTextAction(
                key: const Key('own-receipt-remove'),
                label: text.ownRemovePayment,
                icon: LucideIcons.trash2,
                color: AarastV3Color.danger,
                onPressed: _remove,
              ),
            ),
          const SizedBox(height: AarastV3Space.x6),
        ],
      ),
    );
  }

  Widget _line(String label, String value, {bool strong = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AarastV3Space.x2),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AarastV3Color.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: JourneyType.of(
              JourneyType.body,
              color: AarastV3Color.textMuted,
            ),
          ),
          const SizedBox(width: AarastV3Space.x3),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: JourneyType.of(
                JourneyType.body,
                weight: strong ? JourneyType.bold : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _signature(String label) => Container(
    padding: const EdgeInsets.only(top: AarastV3Space.x2),
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: AarastV3Color.line)),
    ),
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: JourneyType.of(JourneyType.small, color: AarastV3Color.textMuted),
    ),
  );

  Future<void> _remove() async {
    final own = context.read<ProviderOwnBookingsProvider>();
    final text = aarastText;
    final sure = await showJourneySheet<bool>(
      context: context,
      builder: (sheetContext) => JourneySheetBody(
        title: text.ownRemovePaymentTitle(_money(widget.payment.amount)),
        subtitle: text.ownRemovePaymentBody('${widget.payment.receiptNo}'),
        children: [
          JourneyButton(
            key: const Key('own-receipt-remove-confirm'),
            label: text.ownRemovePaymentConfirm,
            background: AarastV3Color.danger,
            expand: true,
            large: true,
            onPressed: () => Navigator.of(sheetContext).pop(true),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    final saved = await own.removePayment(
      widget.booking.id,
      widget.payment.id,
      requestId: _removeRequestId,
    );
    if (!mounted) return;
    if (saved == null) {
      AarastToast.showError(context, own.errorMessage ?? text.ownSaveFailed);
      return;
    }
    AarastToast.showSuccess(context, text.ownRemovedPayment);
    Navigator.of(context).maybePop();
  }

  Future<void> _send() async {
    final chat = whatsAppChatUri(widget.booking.clientPhone);
    if (chat == null) {
      AarastToast.showInfo(context, aarastText.ownReceiptNoPhone);
      return;
    }
    final receipt = _header(
      context.read<ProviderOwnBookingsProvider>().receipt,
    );
    final left = _leftAfter;
    final message = aarastText.ownReceiptMessage(
      '${widget.payment.receiptNo}',
      receipt.business ?? '',
      _clientName,
      _money(widget.payment.amount),
      _words,
      _forLine,
      left == null ? '-' : _money(left),
      formatArabicDate(widget.payment.paidOn),
    );
    final footer = receipt.footer;
    // An old receipt read from the booking now says so to the client too,
    // not only on his screen (review, 2026-12-09).
    final body = _copy == null
        ? '$message\n${aarastText.ownReceiptRebuiltLine}'
        : message;
    final uri = chat.replace(
      queryParameters: {'text': footer == null ? body : '$body\n\n$footer'},
    );
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      AarastToast.showError(context, aarastText.ownSaveFailed);
    }
  }
}
