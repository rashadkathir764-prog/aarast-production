import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/utils/facts_line.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../../marketplace/marketplace_api.dart'
    show MarketplaceBooking, QuoteRequest;
import '../providers/provider_dashboard_provider.dart';
import 'provider_request_parts.dart';

/// p21 «محمد قبل عرضك»: the customer asks to book the day. Confirming
/// re-checks the day on the server (409 `BOOKING_DATE_UNAVAILABLE`), which
/// the note says at day level; the drawn team choice is not here (one
/// booking per day, D-2). «ما أقدر، اعتذر» turns the sheet into the
/// apology, with an optional reason the customer reads (D35).
Future<void> showProviderConfirmSheet(
  BuildContext context, {
  required QuoteRequest? quote,
  required MarketplaceBooking booking,
}) {
  return showJourneySheet<void>(
    context: context,
    builder: (_) => _ConfirmSheet(quote: quote, booking: booking),
  );
}

/// p22's «إلغاء الحجز»: asks first, with an optional reason the customer
/// reads. True when the booking was cancelled.
Future<bool> showProviderCancelSheet(
  BuildContext context, {
  required QuoteRequest? quote,
  required MarketplaceBooking booking,
}) async {
  final cancelled = await showJourneySheet<bool>(
    context: context,
    builder: (_) => _CancelSheet(quote: quote, booking: booking),
  );
  return cancelled ?? false;
}

String _nameOf(QuoteRequest? quote, MarketplaceBooking booking) {
  final named = booking.customerName?.trim() ?? '';
  if (named.isNotEmpty) return named;
  return quote == null ? 'العميل' : providerCustomerName(quote);
}

/// «تأكيد الحجز يحتاج نت» (p43): confirming checks the day on the server,
/// so it never waits on the phone.
class ProviderConfirmNeedsNetwork extends StatelessWidget {
  const ProviderConfirmNeedsNetwork({super.key});

  @override
  Widget build(BuildContext context) {
    return JourneyBox(
      key: const Key('provider-confirm-needs-network'),
      color: AarastV3Color.brandAccentSoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'تأكيد الحجز يحتاج إلى الإنترنت',
            style: JourneyType.of(
              JourneyType.body,
              weight: JourneyType.bold,
              color: AarastV3Color.brandAccentStrong,
            ),
          ),
          Text(
            'يجب أن نتأكد أن اليوم لم يُحجز في اللحظة نفسها.',
            style: JourneyType.of(
              JourneyType.small,
              height: AarastV3Line.reading,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmSheet extends StatefulWidget {
  const _ConfirmSheet({required this.quote, required this.booking});

  final QuoteRequest? quote;
  final MarketplaceBooking booking;

  @override
  State<_ConfirmSheet> createState() => _ConfirmSheetState();
}

class _ConfirmSheetState extends State<_ConfirmSheet> {
  final _reason = TextEditingController();
  bool _declining = false;
  bool _busy = false;
  bool _offline = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    final first = providerFirstName(_nameOf(widget.quote, booking));
    final service = widget.quote?.service?.title.trim() ?? '';
    final day = formatArabicWeekdayDayMonth(booking.eventDate);
    final asks = service.isEmpty
        // RA-MO-303: the customer may be a bride.
        ? 'طلب حجز $day'
        : 'طلب حجز $service · $day';
    final error = _error;
    if (_declining) {
      return JourneySheetBody(
        // Critique ب3, ب4: no verb to the provider, the customer as «لهم».
        title: 'اعتذار من $first؟',
        subtitle: 'يصلهم أن $day لا يناسبك.',
        children: [
          JourneyTextField(
            key: const Key('provider-booking-reason'),
            label: 'السبب (اختياري)',
            hint: 'مثلًا: عندنا ارتباط ذلك اليوم',
            helper: 'يصل إلى $first مع الاعتذار.',
            controller: _reason,
            maxLength: 500,
            minLines: 2,
            maxLines: 4,
          ),
          if (error != null) ...[
            const SizedBox(height: AarastV3Space.x2),
            _ErrorNote(text: error),
          ],
          const SizedBox(height: AarastV3Space.x4),
          JourneyButton(
            key: const Key('provider-booking-decline-send'),
            label: 'إرسال الاعتذار',
            background: AarastV3Color.danger,
            expand: true,
            large: true,
            loading: _busy,
            onPressed: () => _decide('decline'),
          ),
          const SizedBox(height: AarastV3Space.x2),
          JourneyButton.quiet(
            label: 'رجوع',
            expand: true,
            onPressed: _busy
                ? null
                : () => setState(() {
                    _declining = false;
                    _error = null;
                  }),
          ),
        ],
      );
    }
    // What he is confirming: the offer they accepted, before he confirms.
    final accepted = widget.quote?.acceptedOffer;
    return JourneySheetBody(
      // Critique ب4: the customer may be the bride, «them».
      title: '$first قبلوا عرضك',
      subtitle: asks,
      children: [
        if (accepted != null) ...[
          JourneyBox(
            key: const Key('provider-booking-accepted-offer'),
            padding: const EdgeInsets.all(AarastV3Space.x3),
            child: Text(
              factsLine([
                'عرضك: ${providerMoneyLabel(accepted.amount, accepted.currency)}',
                if (accepted.title?.trim().isNotEmpty == true)
                  accepted.title!.trim(),
              ]),
              style: JourneyType.of(JourneyType.body, weight: JourneyType.bold),
            ),
          ),
          const SizedBox(height: AarastV3Space.x2),
        ],
        const JourneyNote(
          icon: LucideIcons.shieldCheck,
          text:
              'نتأكد أن اليوم متاح لحظة ضغطك. إن حُجز في الثانية نفسها أخبرناك.',
        ),
        if (_offline) ...[
          const SizedBox(height: AarastV3Space.x2),
          const ProviderConfirmNeedsNetwork(),
        ] else if (error != null) ...[
          const SizedBox(height: AarastV3Space.x2),
          _ErrorNote(text: error),
        ],
        const SizedBox(height: AarastV3Space.x3),
        JourneyButton(
          key: Key('provider-booking-confirm-${booking.id}'),
          label: 'تأكيد الحجز',
          icon: LucideIcons.check,
          expand: true,
          large: true,
          loading: _busy,
          onPressed: () => _decide('confirm'),
        ),
        const SizedBox(height: AarastV3Space.x2),
        Center(
          child: JourneyTextAction(
            key: Key('provider-booking-decline-${booking.id}'),
            label: 'لا أستطيع، أعتذر',
            onPressed: _busy
                ? null
                : () => setState(() {
                    _declining = true;
                    _error = null;
                    _offline = false;
                  }),
          ),
        ),
      ],
    );
  }

  Future<void> _decide(String action) async {
    final dashboard = context.read<ProviderDashboardProvider>();
    setState(() {
      _busy = true;
      _error = null;
      _offline = false;
    });
    final ok = await dashboard.decideBooking(
      bookingId: widget.booking.id,
      action: action,
      note: action == 'decline' ? _reason.text.trim() : null,
    );
    if (!mounted) return;
    if (!ok) {
      final day = formatArabicWeekday(widget.booking.eventDate);
      setState(() {
        _busy = false;
        _offline = dashboard.lastChangeOffline && action == 'confirm';
        _error = switch (dashboard.errorCode) {
          'BOOKING_DATE_UNAVAILABLE' =>
            'يوم $day لم يعد متاحًا عندك، فلم يتأكد الحجز.',
          // B-20: the day already has as many weddings as he takes.
          'BOOKING_DAY_FULL' =>
            'يوم $day ممتلئ عندك، فلم يتأكد الحجز. ارفع عدد الأعراس في اليوم من «ملفي».',
          _ => dashboard.errorMessage ?? 'لم نتمكن من حفظ قرارك. أعد المحاولة.',
        };
      });
      return;
    }
    AarastToast.showSuccess(
      context,
      action == 'confirm' ? 'تأكد الحجز، وأُبلغوا بذلك.' : 'وصلهم اعتذارك.',
    );
    Navigator.of(context).pop();
  }
}

class _CancelSheet extends StatefulWidget {
  const _CancelSheet({required this.quote, required this.booking});

  final QuoteRequest? quote;
  final MarketplaceBooking booking;

  @override
  State<_CancelSheet> createState() => _CancelSheetState();
}

class _CancelSheetState extends State<_CancelSheet> {
  final _reason = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final first = providerFirstName(_nameOf(widget.quote, widget.booking));
    final day = formatArabicWeekdayDayMonth(widget.booking.eventDate);
    final error = _error;
    final service = widget.quote?.service?.title.trim() ?? '';
    return JourneySheetBody(
      title: 'إلغاء حجز $first؟',
      subtitle: 'يصلهم أن حجز $day أُلغي، ويعود اليوم متاحًا في تقويمك.',
      children: [
        // PROVIDER_JOURNEY §4 «يلغي بسبب مع تحذير»: a confirmed booking is
        // a wedding day counting on him.
        if (widget.booking.isConfirmed) ...[
          JourneyNote(
            key: const Key('provider-booking-cancel-warning'),
            icon: LucideIcons.alertTriangle,
            tone: JourneyNoteTone.warn,
            color: AarastV3Color.danger,
            soft: AarastV3Color.dangerSoft,
            text: service.isEmpty
                ? 'عرسهم يوم $day يبقى بدونك، وقد لا يجدون غيرك في هذا الوقت.'
                : 'عرسهم يوم $day يبقى بدون $service، وقد لا يجدون غيرك في هذا الوقت.',
          ),
          const SizedBox(height: AarastV3Space.x3),
        ],
        JourneyTextField(
          key: const Key('provider-booking-reason'),
          label: 'السبب (اختياري)',
          hint: 'مثلًا: طرأ عندنا ظرف',
          helper: 'يصل إلى $first مع الإلغاء.',
          controller: _reason,
          maxLength: 500,
          minLines: 2,
          maxLines: 4,
        ),
        if (error != null) ...[
          const SizedBox(height: AarastV3Space.x2),
          _ErrorNote(text: error),
        ],
        const SizedBox(height: AarastV3Space.x4),
        JourneyButton(
          key: const Key('provider-booking-cancel-send'),
          label: 'ألغِ الحجز',
          background: AarastV3Color.danger,
          expand: true,
          large: true,
          loading: _busy,
          onPressed: _cancel,
        ),
        const SizedBox(height: AarastV3Space.x2),
        JourneyButton.quiet(
          label: 'رجوع',
          expand: true,
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
        ),
      ],
    );
  }

  Future<void> _cancel() async {
    final dashboard = context.read<ProviderDashboardProvider>();
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await dashboard.decideBooking(
      bookingId: widget.booking.id,
      action: 'cancel',
      note: _reason.text.trim(),
    );
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _busy = false;
        _error = dashboard.errorMessage ?? 'لم نتمكن من إلغاء الحجز.';
      });
      return;
    }
    Navigator.of(context).pop(true);
  }
}

class _ErrorNote extends StatelessWidget {
  const _ErrorNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return JourneyNote(
      key: const Key('provider-booking-error'),
      text: text,
      icon: LucideIcons.alertCircle,
      color: AarastV3Color.danger,
      soft: AarastV3Color.dangerSoft,
    );
  }
}
