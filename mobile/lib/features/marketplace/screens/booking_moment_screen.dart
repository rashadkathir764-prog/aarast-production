import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/utils/facts_line.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../../finance/finance_api.dart' show FinanceProvider;
import '../models/marketplace_models.dart' show bookingStatusLabel;
import '../providers/marketplace_provider.dart';
import '../widgets/provider_board_view.dart' show providerServiceIcon;
import '../widgets/provider_details_view.dart' show providerMoneyLabel;

/// y09: the provider confirmed the booking. Shown once per phone when the
/// providers tab first sees the confirmation. «صار محجوز 4 من 6» is left
/// out: the plan keeps no list of the providers it needs (C25).
class BookingMomentScreen extends StatefulWidget {
  const BookingMomentScreen({
    required this.weddingPlanId,
    required this.quoteId,
    super.key,
  });

  final String weddingPlanId;
  final String quoteId;

  @override
  State<BookingMomentScreen> createState() => _BookingMomentScreenState();
}

class _BookingMomentScreenState extends State<BookingMomentScreen> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  /// A notification can open this first, so it reads the plan itself; the
  /// route's gate has checked this account.
  Future<void> _load() async {
    if (!mounted) return;
    final finance = context.read<FinanceProvider?>();
    final marketplace = context.read<ProviderMarketplaceProvider>();
    marketplace.configureAccountScope(
      includeAccountData: true,
      weddingPlanId: widget.weddingPlanId,
    );
    await Future.wait([
      marketplace.loadScopedQuoteRequests(),
      if (finance != null &&
          finance.loadedPlanId != widget.weddingPlanId &&
          !finance.isLoading)
        finance.loadMoney(widget.weddingPlanId),
    ]);
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final quote = context
        .watch<ProviderMarketplaceProvider>()
        .quotesForPlan(widget.weddingPlanId)
        .where((quote) => quote.id == widget.quoteId)
        .firstOrNull;
    final booking = quote?.booking;
    if (quote == null || booking == null) {
      if (_loading) {
        return _framed(
          const JourneyListState(
            phase: JourneyListPhase.loading,
            section: JourneySection.providers,
          ),
        );
      }
      // RA-MO-253: with no booking found (deleted, another plan's, the
      // server out of reach with no copy) this still said «طلب الحجز انقبل
      // · ليلتك محجوزة». The page says what it knows.
      final failed = context
          .watch<ProviderMarketplaceProvider>()
          .quoteRequestsErrorMessage;
      return _framed(
        JourneyMoment(
          color: context.accent.primary,
          eyebrow: failed == null ? 'الحجز' : 'لم يصل',
          title: failed == null
              ? 'لم نجد هذا الحجز'
              : 'لم نتمكن من قراءة الحجز',
          subtitle: failed ?? 'ربما أُلغي، أو هو لخطة أخرى غير المفتوحة الآن.',
          body: const SizedBox.shrink(),
          action: failed == null
              ? 'حسنًا'
              : context.say('أعد المحاولة', 'أعيدي المحاولة'),
          onAction: failed == null
              ? _close
              : () {
                  setState(() => _loading = true);
                  _load();
                },
        ),
      );
    }
    // The same notification, opened after the booking was cancelled or
    // declined, said «ليلتك محجوزة» of a night that is not.
    if (booking.lifecycleStatus != 'CONFIRMED') {
      final who = quote.provider?.businessName ?? '';
      return _framed(
        JourneyMoment(
          color: context.accent.primary,
          eyebrow: 'تغيّر الحجز',
          title: who.isEmpty
              ? 'هذا الحجز لم يعد مؤكدًا'
              : 'الحجز عند $who\nلم يعد مؤكدًا',
          subtitle: bookingStatusLabel(booking),
          body: const SizedBox.shrink(),
          action: context.say('اعرض الحجوزات', 'اعرضي الحجوزات'),
          onAction: () => _go(AppRouter.planBookings(widget.weddingPlanId)),
        ),
      );
    }

    final finance = context.watch<FinanceProvider?>();
    final money = finance?.loadedPlanId == widget.weddingPlanId
        ? finance
        : null;
    final offerId = booking.quoteOfferId ?? quote.acceptedOffer?.id;
    final cost = money?.costs
        .where((cost) => offerId != null && cost.quoteOfferId == offerId)
        .firstOrNull;
    final schedule = cost == null
        ? null
        : (money!.dueSchedules
                  .where((item) => item.costId == cost.id && item.isPending)
                  .toList()
                ..sort((a, b) => a.dueDate.compareTo(b.dueDate)))
              .firstOrNull;

    final service = quote.service?.category?.nameAr ?? quote.service?.title;
    final offer = quote.acceptedOffer;
    String? shown(String? amount) {
      final label = providerMoneyLabel(amount, offer?.currency);
      if (label == null) return null;
      return finance?.shownAmount(label) ?? label;
    }

    final price = shown(offer?.amount);
    final scheduleAmount = schedule == null ? null : shown(schedule.amount);
    final scheduleName = schedule?.note?.trim().isNotEmpty == true
        ? schedule!.note!.trim()
        : 'العربون';
    final name = quote.provider?.businessName ?? service ?? '';

    // Recording a payment needs the right to; a reader who only sees the
    // money was sent to a page that says «هذا القسم مو مفتوح لك».
    final records = money?.canSettleMoney ?? false;
    final (String action, VoidCallback onAction) = !records
        ? ('حسنًا', _close)
        : schedule != null
        ? (
            '${context.say('سجّل', 'سجّلي')} $scheduleName',
            () => _go(
              AppRouter.moneySchedulePay(
                widget.weddingPlanId,
                cost!.id,
                schedule.id,
              ),
            ),
          )
        : cost != null
        ? (
            context.say('سجّل العربون', 'سجّلي العربون'),
            () => _go(
              AppRouter.moneyPaymentCreate(widget.weddingPlanId, cost.id),
            ),
          )
        : ('حسنًا', _close);

    return _framed(
      JourneyMoment(
        color: context.accent.primary,
        eyebrow: 'قُبل طلب الحجز',
        title: 'ليلتك محجوزة\nعند $name',
        subtitle: factsLine([
          formatArabicWeekdayDayMonth(booking.eventDate),
          ?_period(quote.message),
        ]),
        body: JourneyGlassRows(
          rows: [
            if (service != null && price != null)
              (providerServiceIcon(service), service, price),
            if (schedule != null && scheduleAmount != null)
              (
                LucideIcons.calendarClock,
                scheduleName,
                '$scheduleAmount · ${formatArabicDayMonth(schedule.dueDate)}',
              ),
          ],
        ),
        action: action,
        onAction: onAction,
      ),
    );
  }

  Widget _framed(Widget moment) =>
      AarastScreenFrame(backgroundColor: context.accent.primary, child: moment);

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRouter.planProviders(widget.weddingPlanId));
    }
  }

  void _go(String location) => context.pushReplacement(location);
}

/// «بعد المغرب» from the request's «الفترة: الليل · بعد المغرب» (f07).
String? _period(String? message) {
  for (final line in (message ?? '').split('\n')) {
    final text = line.trim();
    if (text.startsWith('الفترة:')) {
      final period = text.substring('الفترة:'.length).trim();
      if (period.isEmpty) return null;
      return period.split(' · ').last;
    }
  }
  return null;
}
