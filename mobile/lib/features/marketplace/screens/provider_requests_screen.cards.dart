part of 'provider_requests_screen.dart';

/// A fixed dimension of this layout, not a spacing step (D74).
const _offerCardWidth = 240.0;

/// Offers side by side: two share the width, more scroll sideways.
class _OffersRow extends StatelessWidget {
  const _OffersRow({
    required this.offers,
    required this.busy,
    required this.onChoose,
    required this.onDecline,
    required this.onChat,
    this.amountHidden = false,
  });

  final List<QuoteRequest> offers;
  final bool busy;

  /// The reader does not see the plan's money, so the offers came without
  /// their amounts.
  final bool amountHidden;

  /// Null once one of the service's offers was chosen: a second choice would
  /// put a second agreement on the same item.
  final ValueChanged<QuoteRequest>? onChoose;
  final ValueChanged<QuoteRequest> onDecline;
  final ValueChanged<QuoteRequest> onChat;

  @override
  Widget build(BuildContext context) {
    final choose = onChoose;
    Widget card(QuoteRequest quote, {bool alignActions = true}) => _OfferCard(
      key: ValueKey('requests-offer-${quote.id}'),
      quote: quote,
      busy: busy,
      alignActions: alignActions,
      amountHidden: amountHidden,
      onChoose: choose == null ? null : () => choose(quote),
      onDecline: () => onDecline(quote),
      onChat: () => onChat(quote),
    );
    if (offers.length == 1) return card(offers.single, alignActions: false);
    if (offers.length == 2) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: card(offers[0])),
            const SizedBox(width: AarastV3Space.x2),
            Expanded(child: card(offers[1])),
          ],
        ),
      );
    }
    // Three or more scroll sideways, as tall as the fullest offer: the row
    // takes its height from what the offers say, not a number (D118).
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < offers.length; index++) ...[
              if (index > 0) const SizedBox(width: AarastV3Space.x2),
              SizedBox(width: _offerCardWidth, child: card(offers[index])),
            ],
          ],
        ),
      ),
    );
  }
}

/// B-07: an extra's price, grouped, with the offer's currency.
String providerOfferExtraPrice(String raw, String? currency) {
  final value = num.tryParse(raw.replaceAll(',', ''));
  if (value == null) return raw;
  return fullMoneyParts(value, currencyCode: currency ?? 'YER').plainText;
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.quote,
    required this.busy,
    required this.onChoose,
    required this.onDecline,
    required this.onChat,
    this.amountHidden = false,
    this.alignActions = false,
    super.key,
  });

  final QuoteRequest quote;
  final bool busy;
  final bool amountHidden;

  /// Side by side the cards are one height; their «اختر هذا» sit on one
  /// line at the foot, not wherever each offer's words end (walk
  /// offer_to_booking, 2026-12-06).
  final bool alignActions;
  final VoidCallback? onChoose;
  final VoidCallback onDecline;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    final offer = quote.pendingOffer!;
    final amount = offerAmountLabel(offer);
    // The offer's title when it is not the service's, which is said just
    // above it («صور وفيديو» was written twice on a card).
    final service = quote.service?.title.trim();
    final details = [offer.title, offer.message]
        .map((line) => line?.trim() ?? '')
        .where((line) => line.isNotEmpty && line != service)
        .toList();
    final until = offer.validUntil;
    final ends = until == null ? null : offerEndsLabel(until, appNow());
    final provider = quote.provider;
    return JourneyBox(
      padding: const EdgeInsets.all(AarastV3Space.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            quoteProviderName(quote),
            style: JourneyType.of(JourneyType.lead, weight: JourneyType.bold),
          ),
          const SizedBox(height: AarastV3Space.x2),
          // RA-MO-248: «بدون مبلغ» was a false word about an offer whose
          // amount the server kept from this reader.
          if (amount == null && amountHidden)
            Text(
              'السعر عند من يدير المال',
              key: ValueKey('requests-offer-amount-hidden-${quote.id}'),
              style: JourneyType.of(
                JourneyType.body,
                weight: JourneyType.bold,
                color: AarastV3Color.textMuted,
              ),
            )
          else
            Text(
              amount ?? 'بلا مبلغ',
              style: JourneyType.of(
                JourneyType.pageTitle,
                weight: JourneyType.bold,
              ),
            ),
          if (quote.service?.title case final service?)
            Text(
              service,
              style: JourneyType.of(
                JourneyType.small,
                color: AarastV3Color.textMuted,
              ),
            ),
          // B-06: what changed in the version he chooses («ايش تغيّر»).
          if (offer.versionNo > 1)
            Text(
              factsLine([
                'نسخة ${offer.versionNo}',
                ?quoteOfferChangeLine(
                  changes: offer.changes,
                  currency: offer.currency,
                  own: false,
                ),
              ]),
              key: ValueKey('requests-offer-version-${quote.id}'),
              style: JourneyType.of(
                JourneyType.small,
                weight: JourneyType.bold,
                color: AarastV3Color.amber,
              ),
            ),
          const SizedBox(height: AarastV3Space.x2),
          for (final line in details)
            Padding(
              padding: const EdgeInsets.only(bottom: AarastV3Space.x1),
              child: Text(
                line,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: JourneyType.of(JourneyType.body),
              ),
            ),
          // B-07: what the price covers, and the delivery promise (B-23).
          if (offer.lines.isNotEmpty) ...[
            for (final line in offer.lines)
              Padding(
                key: ValueKey('requests-offer-line-${quote.id}-${line.label}'),
                padding: const EdgeInsets.only(bottom: AarastV3Space.x1),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      line.isExcluded
                          ? LucideIcons.minus
                          : line.isExtra
                          ? LucideIcons.plus
                          : LucideIcons.check,
                      size: AarastV3Icon.sm,
                      color: line.isExcluded
                          ? AarastV3Color.danger
                          : AarastV3Color.mint,
                    ),
                    const SizedBox(width: AarastV3Space.x1),
                    Expanded(
                      child: Text(
                        factsLine([
                          line.isExcluded
                              ? 'لا يشمل: ${line.label}'
                              : line.isExtra
                              ? 'إضافة: ${line.label}'
                              : line.label,
                          if (line.amount case final price?)
                            providerOfferExtraPrice(price, offer.currency),
                        ]),
                        style: JourneyType.of(JourneyType.body),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AarastV3Space.x1),
          ],
          if (offer.deliveryDays case final days?)
            Text(
              'التسليم خلال ${arabicDays(days)} بعد العرس',
              key: ValueKey('requests-offer-delivery-${quote.id}'),
              style: JourneyType.of(
                JourneyType.small,
                color: AarastV3Color.textMuted,
              ),
            ),
          if (provider != null && provider.ratingCount > 0)
            Row(
              children: [
                // Critique ز2: the one dark star colour everywhere.
                const Icon(
                  LucideIcons.star,
                  size: AarastV3Icon.sm,
                  color: AarastV3Color.brandAccentStrong,
                ),
                Flexible(
                  child: Text(
                    ' ${provider.ratingAverage.toStringAsFixed(1)} (${provider.ratingCount})',
                    style: JourneyType.of(
                      JourneyType.body,
                      weight: JourneyType.bold,
                    ),
                  ),
                ),
              ],
            ),
          if (ends != null)
            Text(
              ends,
              style: JourneyType.of(
                JourneyType.small,
                color: AarastV3Color.brandAccentStrong,
              ),
            ),
          if (alignActions) const Spacer(),
          const SizedBox(height: AarastV3Space.x3),
          if (onChoose != null)
            JourneyButton(
              key: ValueKey('requests-choose-${quote.id}'),
              label: context.say('اختر هذا', 'اختاري هذا'),
              background: context.accent.primary,
              expand: true,
              loading: busy,
              onPressed: busy ? null : onChoose,
            ),
          const SizedBox(height: AarastV3Space.x1),
          Wrap(
            spacing: 4,
            children: [
              JourneyTextAction(
                key: ValueKey('requests-decline-${quote.id}'),
                label: 'لا يناسبني',
                color: AarastV3Color.textMuted,
                onPressed: busy ? null : onDecline,
              ),
              JourneyTextAction(
                key: ValueKey('requests-chat-${quote.id}'),
                label: 'المحادثة',
                icon: LucideIcons.messageCircle,
                color: context.accent.primary,
                onPressed: onChat,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The chosen provider: the booking's state and its one next step.
class _ChosenCard extends StatelessWidget {
  const _ChosenCard({
    required this.quote,
    required this.busy,
    required this.onBook,
    required this.onCancelBooking,
    required this.onViewCost,
    required this.onRate,
    required this.onChat,
    this.onChangeDay,
    this.onConfirmDelivery,
    this.paidLine,
    this.mayBook = true,
  });

  final QuoteRequest quote;
  final bool busy;

  /// Q-65 (أ), D127: asking for the booking puts the agreement in the
  /// money, so it is offered only with the money right.
  final bool mayBook;

  /// What the agreement in the money stands at: paid and left.
  final String? paidLine;
  final VoidCallback onBook;
  final VoidCallback onCancelBooking;
  final VoidCallback onViewCost;
  final VoidCallback onRate;
  final VoidCallback onChat;

  /// B-24: ask the provider for another day.
  final VoidCallback? onChangeDay;

  /// B-23: confirm the provider's delivery.
  final VoidCallback? onConfirmDelivery;

  @override
  Widget build(BuildContext context) {
    final booking = quote.booking;
    final completed = booking?.lifecycleStatus == 'COMPLETED';
    // B-22: the provider reported «ما صار».
    final notHappened = booking?.lifecycleStatus == 'NOT_HAPPENED';
    final change = booking?.change;
    final (String label, Color color, Color soft) = switch (booking?.status) {
      _ when notHappened => (
        'لم يتمّ',
        AarastV3Color.textMuted,
        AarastV3Color.canvas,
      ),
      _ when completed => ('تمّ', AarastV3Color.mint, AarastV3Color.mintSoft),
      // RA-MO-263: its day passed unanswered; it is over.
      _ when booking?.isUnansweredPast == true => (
        'انتهى',
        AarastV3Color.textMuted,
        AarastV3Color.canvas,
      ),
      'CONFIRMED' => ('محجوز', AarastV3Color.mint, AarastV3Color.mintSoft),
      'REQUESTED' => (
        'ينتظر تأكيدهم',
        AarastV3Color.brandAccentStrong,
        AarastV3Color.brandAccentSoft,
      ),
      'DECLINED' => (
        'اعتذر المزوّد',
        AarastV3Color.danger,
        AarastV3Color.dangerSoft,
      ),
      'CANCELLED' => ('ملغي', AarastV3Color.textMuted, AarastV3Color.canvas),
      'EXPIRED' => ('انتهى', AarastV3Color.textMuted, AarastV3Color.canvas),
      _ => (
        context.say('اخترته', 'اخترتِه'),
        context.accent.primary,
        context.accent.primarySoft,
      ),
    };
    final detail = switch (booking?.status) {
      // RA-BE-46: their own absence leaves the review open.
      _ when notHappened && booking!.notHappenedReason == 'WE_DID_NOT_ATTEND' =>
        context.say(
          'قالوا إنهم لم يحضروا. قيّمهم ليستفيد غيرك.',
          'قالوا إنهم لم يحضروا. قيّميهم ليستفيد غيركِ.',
        ),
      _ when notHappened =>
        'سجّلوا أن الحجز لم يتمّ. إن كانت عندك ملاحظة فكلّم الدعم.',
      // B-23: the delivery, then its confirmation.
      _ when completed && booking!.canConfirmDelivery =>
        'سلّموك${booking.deliveryLink == null ? '' : ' · الرابط في المحادثة وفي الأسفل'}',
      _ when completed => context.say(
        'مرّ يوم الحجز. قيّمهم ليستفيد غيرك.',
        'مرّ يوم الحجز. قيّميهم ليستفيد غيركِ.',
      ),
      'CONFIRMED' when change != null && change.isPending =>
        '${context.say('طلبت', 'طلبتِ')} نقله إلى ${formatArabicDayMonth(change.toDate)} · ينتظر ردهم',
      'CONFIRMED' when change != null && change.isDeclined =>
        'لا يناسبهم ${formatArabicDayMonth(change.toDate)}${change.declineReason == null ? '' : ': ${change.declineReason}'} · الحجز باقٍ في ${formatArabicDayMonth(booking!.eventDate)}',
      'CONFIRMED' =>
        'أكّدوا ${formatArabicDayMonth(booking!.eventDate)} · نذكّركم قبله بأسبوع وبيوم',
      _ when booking?.isUnansweredPast == true =>
        'مرّ يوم الحجز ولم يردّوا، فانتهى الطلب',
      'REQUESTED' =>
        '${context.say('طلبت', 'طلبتِ')} ${formatArabicDayMonth(booking!.eventDate)} · ينتظر ردهم',
      'DECLINED' =>
        booking!.note?.trim().isNotEmpty == true
            ? 'اعتذروا: ${booking.note!.trim()}'
            : 'اعتذروا عن ${formatArabicDayMonth(booking.eventDate)}',
      'CANCELLED' => 'أُلغي الحجز',
      // B-42: the request waited while his account was stopped.
      'EXPIRED' => 'انتهى طلب الحجز، المزوّد موقوف مؤقتًا',
      _ => aarastText.providersChosenAskDay(
        context.journeyProfile.wedding,
        context.gender,
      ),
    };
    final amount = offerAmountLabel(quote.acceptedOffer);
    return JourneyBox(
      key: ValueKey('requests-chosen-${quote.id}'),
      padding: const EdgeInsets.all(AarastV3Space.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  quoteProviderName(quote),
                  style: JourneyType.of(
                    JourneyType.lead,
                    weight: JourneyType.bold,
                  ),
                ),
              ),
              JourneyTag(label: label, color: color, soft: soft),
            ],
          ),
          if (amount != null)
            Text(
              amount,
              style: JourneyType.of(JourneyType.lead, weight: JourneyType.bold),
            ),
          if (paidLine case final paid?)
            Text(
              paid,
              key: ValueKey('requests-chosen-paid-${quote.id}'),
              style: JourneyType.of(
                JourneyType.small,
                weight: JourneyType.bold,
                color: AarastV3Color.textMuted,
              ),
            ),
          Text(
            detail,
            style: JourneyType.of(
              JourneyType.small,
              color: AarastV3Color.textMuted,
            ),
          ),
          if (booking?.deliveryLink case final link?
              when booking!.deliveredAt != null)
            SelectableText(
              link,
              key: ValueKey('requests-delivery-link-${quote.id}'),
              style: JourneyType.of(
                JourneyType.small,
                color: context.accent.primary,
              ),
            ),
          const SizedBox(height: AarastV3Space.x2),
          if (completed &&
              booking!.canConfirmDelivery &&
              onConfirmDelivery != null)
            JourneyButton(
              key: ValueKey('requests-confirm-delivery-${quote.id}'),
              label: context.say('استلمت', 'استلمتِ'),
              icon: LucideIcons.packageCheck,
              // D180 (4): no green button; the plan's colour.
              expand: true,
              onPressed: busy ? null : onConfirmDelivery,
            )
          // RA-MO-246: «قالوا إنهم ما حضروا. قيّمهم» had no button to do it.
          else if (booking?.canBeReviewed == true)
            JourneyButton(
              key: ValueKey('requests-rate-${quote.id}'),
              label:
                  '${context.say('قيّم', 'قيّمي')} ${quoteProviderName(quote)}',
              icon: LucideIcons.star,
              background: AarastV3Color.brandAccentStrong,
              expand: true,
              onPressed: onRate,
            )
          else if ((booking == null || booking.canRequestAgain) && !mayBook)
            const JourneyNote(
              key: ValueKey('requests-book-by-money'),
              text:
                  'طلب الحجز يضيف اتفاقه في المال، فهو عند صاحب الخطة أو من يدير مالها.',
              icon: LucideIcons.lock,
            )
          else if (booking == null || booking.canRequestAgain)
            JourneyButton(
              key: ValueKey('requests-book-${quote.id}'),
              label: booking == null
                  ? context.say('اطلب الحجز', 'اطلبي الحجز')
                  : context.say('اطلب الحجز مجددًا', 'اطلبي الحجز مجددًا'),
              icon: LucideIcons.calendarCheck,
              background: context.accent.primary,
              expand: true,
              onPressed: busy ? null : onBook,
            ),
          Wrap(
            spacing: 4,
            children: [
              if (quote.costSuggestion?.canViewCost == true)
                JourneyTextAction(
                  key: ValueKey('requests-view-cost-${quote.id}'),
                  label: context.say(
                    'اعرض البند في المال',
                    'اعرضي البند في المال',
                  ),
                  icon: LucideIcons.wallet,
                  color: context.accent.primary,
                  onPressed: onViewCost,
                ),
              JourneyTextAction(
                key: ValueKey('requests-chosen-chat-${quote.id}'),
                label: 'المحادثة',
                icon: LucideIcons.messageCircle,
                color: context.accent.primary,
                onPressed: onChat,
              ),
              // B-24: a confirmed booking moves before its day.
              if (booking != null &&
                  onChangeDay != null &&
                  !completed &&
                  !notHappened &&
                  booking.canAskChange(appNow()))
                JourneyTextAction(
                  key: ValueKey('requests-change-day-${quote.id}'),
                  label: context.say('غيّر الموعد', 'غيّري الموعد'),
                  icon: LucideIcons.calendarClock,
                  color: context.accent.primary,
                  onPressed: busy ? null : onChangeDay,
                ),
              // The server cancels only before the day (booking-policy), so a
              // completed booking has no cancel to offer.
              if (booking != null &&
                  booking.isOpen &&
                  !completed &&
                  !notHappened)
                JourneyTextAction(
                  key: ValueKey('requests-cancel-booking-${quote.id}'),
                  label: booking.isConfirmed
                      ? context.say('ألغِ الحجز', 'ألغي الحجز')
                      : context.say('ألغِ الطلب', 'ألغي الطلب'),
                  color: AarastV3Color.danger,
                  onPressed: busy ? null : onCancelBooking,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// w31 «العرض انتهى»: ask again; nothing stays stuck.
class _ExpiredCard extends StatelessWidget {
  const _ExpiredCard({required this.quote, required this.onAskAgain});

  final QuoteRequest quote;
  final VoidCallback onAskAgain;

  @override
  Widget build(BuildContext context) {
    final offer = quote.expiredOffer;
    final until = offer?.validUntil;
    final amount = offerAmountLabel(offer);
    return Column(
      key: ValueKey('requests-expired-${quote.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        JourneyBox(
          color: AarastV3Color.line,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    LucideIcons.clock,
                    size: AarastV3Icon.md,
                    color: AarastV3Color.textMuted,
                  ),
                  const SizedBox(width: AarastV3Space.x2),
                  Expanded(
                    child: Text(
                      until == null
                          ? 'عرض ${quoteProviderName(quote)} انتهى'
                          : 'عرض ${quoteProviderName(quote)} انتهى ${formatArabicDayMonth(until)}',
                      style: JourneyType.of(
                        JourneyType.lead,
                        weight: JourneyType.bold,
                        color: AarastV3Color.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
              if (amount != null || offer?.title != null) ...[
                const SizedBox(height: AarastV3Space.x2),
                Text(
                  factsLine([?amount, ?offer?.title]),
                  style: JourneyType.of(
                    JourneyType.lead,
                    weight: JourneyType.bold,
                    color: AarastV3Color.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AarastV3Space.x2),
        JourneyButton(
          key: ValueKey('requests-new-${quote.id}'),
          label: context.say('اطلب عرضًا جديدًا', 'اطلبي عرضًا جديدًا'),
          icon: LucideIcons.refreshCw,
          background: context.accent.primary,
          expand: true,
          onPressed: onAskAgain,
        ),
        const SizedBox(height: AarastV3Space.x1),
        Text(
          'قد يتغير السعر في العرض الجديد.',
          style: JourneyType.of(
            JourneyType.small,
            color: AarastV3Color.textMuted,
          ),
        ),
      ],
    );
  }
}

/// What happens to the offer's agreement in the money when its booking is
/// cancelled (Q-56): taken out, or kept.
enum _AgreementAfterCancel { keep, remove }

/// x11, what cancelling does before it happens. Q-56 (أ), D127: it asks in
/// the same sheet what happens to the agreement in the money. It can be
/// taken out only while it has no payment on record (the ledger keeps every
/// payment); otherwise the sheet says why it stays.
class _CancelBookingSheet extends StatefulWidget {
  const _CancelBookingSheet({
    required this.quote,
    required this.agreement,
    required this.managesMoney,
  });

  final QuoteRequest quote;

  /// The offer's agreement in the money, as this sheet reads it.
  final _AgreementState agreement;
  final bool managesMoney;

  @override
  State<_CancelBookingSheet> createState() => _CancelBookingSheetState();
}

/// The offer's agreement as the cancel sheet reads it.
enum _AgreementState {
  /// None in the money.
  none,

  /// One is there, but this reader cannot read the money.
  unread,

  /// Nothing on record was paid on it, so it can be taken out.
  removable,

  /// A payment is on record; the ledger keeps it, so the agreement stays.
  paid,
}

class _CancelBookingSheetState extends State<_CancelBookingSheet> {
  _AgreementAfterCancel? _choice;

  /// The question is asked only when its answer can be carried out.
  bool get _asks =>
      widget.managesMoney && widget.agreement == _AgreementState.removable;

  /// What the sheet says of the agreement when it does not ask.
  String? _agreementLine(BuildContext context) {
    if (widget.agreement == _AgreementState.none) return null;
    if (widget.agreement == _AgreementState.unread || !widget.managesMoney) {
      return 'الاتفاق يبقى في المال، ومن يدير المال يستطيع حذفه.';
    }
    return context.say(
      'الاتفاق يبقى في المال لأن عليه دفعات مسجّلة. إن أعادوا لك شيئًا، فسجّله من هناك.',
      'الاتفاق يبقى في المال لأن عليه دفعات مسجّلة. إن أعادوا لكِ شيئًا، فسجّليه من هناك.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final quote = widget.quote;
    final confirmed = quote.booking?.isConfirmed == true;
    final asks = _asks;
    final line = asks ? null : _agreementLine(context);
    Widget effect(IconData icon, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AarastV3Space.x2),
      child: Row(
        children: [
          Icon(icon, size: AarastV3Icon.md, color: AarastV3Color.textMuted),
          const SizedBox(width: AarastV3Space.x2),
          Expanded(child: Text(text, style: JourneyType.of(JourneyType.body))),
        ],
      ),
    );
    return JourneySheetBody(
      title: confirmed
          ? 'إلغاء حجز ${quoteProviderName(quote)}'
          : 'إلغاء طلب الحجز',
      subtitle: 'قبل أن تُلغي، هذا ما سيحدث',
      children: [
        JourneyBox(
          padding: AarastV3Density.tagInsets,
          child: Column(
            children: [
              effect(LucideIcons.bellRing, 'يصلهم خبر الإلغاء'),
              effect(LucideIcons.calendarX, 'يعود اليوم فارغًا في جدولهم'),
              if (line != null) effect(LucideIcons.wallet, line),
            ],
          ),
        ),
        if (asks) ...[
          const SizedBox(height: AarastV3Space.x4),
          Text(
            'والاتفاق الذي في مالك؟',
            style: JourneyType.of(JourneyType.body, weight: JourneyType.bold),
          ),
          const SizedBox(height: AarastV3Space.x2),
          JourneyOption(
            key: const ValueKey('requests-cancel-agreement-remove'),
            title: context.say(
              'احذف الاتفاق من المال',
              'احذفي الاتفاق من المال',
            ),
            selected: _choice == _AgreementAfterCancel.remove,
            onTap: () => setState(() => _choice = _AgreementAfterCancel.remove),
          ),
          const SizedBox(height: AarastV3Space.x2),
          JourneyOption(
            key: const ValueKey('requests-cancel-agreement-keep'),
            title: context.say('أبقِه', 'أبقيه'),
            subtitle: context.say(
              'دفعت عربونًا أو تريد متابعته',
              'دفعتِ عربونًا أو تريدين متابعته',
            ),
            selected: _choice == _AgreementAfterCancel.keep,
            onTap: () => setState(() => _choice = _AgreementAfterCancel.keep),
          ),
        ],
        const SizedBox(height: AarastV3Space.x4),
        JourneyButton(
          key: const ValueKey('requests-cancel-booking-confirm'),
          label: confirmed
              ? context.say('ألغِ الحجز', 'ألغي الحجز')
              : context.say('ألغِ الطلب', 'ألغي الطلب'),
          background: AarastV3Color.danger,
          expand: true,
          large: true,
          // Nothing goes before the agreement's question is answered.
          onPressed: asks && _choice == null
              ? null
              : () => Navigator.of(
                  context,
                ).pop(_choice ?? _AgreementAfterCancel.keep),
        ),
      ],
    );
  }
}
