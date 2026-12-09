import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/plan_day.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/utils/facts_line.dart';
import '../../../core/utils/offer_ends.dart';
import '../../marketplace/marketplace_api.dart'
    show MarketplaceBooking, QuoteRequest;
import '../../../core/l10n/aarast_text.dart';
import '../data/provider_own_bookings.dart';
import '../providers/provider_dashboard_provider.dart';
import '../providers/provider_own_bookings_provider.dart';
import '../widgets/provider_day_sheet.dart';
import '../widgets/provider_first_steps.dart';
import '../widgets/provider_own_booking_card.dart' show ownMoney;
import '../widgets/provider_own_words.dart';
import '../widgets/provider_join_parts.dart';
import '../widgets/provider_request_parts.dart';
import '../widgets/provider_waiting_hero.dart';

/// p13 «الرئيسية»: who waits for him, who accepted his offer and asks to
/// book, and his confirmed weddings this week. The waiting count is the new
/// requests (SENT and VIEWED), with when the first of them ends (seven days
/// to answer, B-04). Before his first request it is p14
/// ([ProviderFirstSteps]).
class ProviderHomeTab extends StatelessWidget {
  const ProviderHomeTab({required this.onOpenTab, super.key});

  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<ProviderDashboardProvider>();
    final profile = dashboard.profile;
    return RefreshIndicator(
      color: AarastV3Color.primary,
      onRefresh: dashboard.loadDashboard,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AarastV3Space.x4,
          AarastV3Space.x2,
          AarastV3Space.x4,
          AarastV3Density.pageBottom,
        ),
        children: [
          if (profile == null)
            dashboard.isLoading
                ? const JourneyListState(
                    phase: JourneyListPhase.loading,
                    section: JourneySection.home,
                  )
                : JourneyListState(
                    phase: JourneyListPhase.empty,
                    section: JourneySection.home,
                    emptyIcon: LucideIcons.store,
                    emptyTitle: 'أكمل طلب الانضمام',
                    emptyMessage: 'بعد الموافقة تستقبل طلبات العرسان هنا.',
                    emptyAction: 'طلب الانضمام',
                    onEmptyAction: () => context.push(AppRouter.providerApply),
                  )
          else ...[
            const SizedBox(height: AarastV3Space.x2),
            ProviderIdentityRow(
              name: profile.businessName,
              kind: providerKindLine(
                category: profile.primaryCategory?.nameAr,
                city: profile.city?.nameAr,
              ),
              trailing: JourneyRoundButton(
                key: const Key('provider-home-notifications'),
                icon: LucideIcons.bell,
                tooltip: 'الإشعارات',
                onPressed: () => context.push(AppRouter.providerNotifications),
              ),
            ),
            const SizedBox(height: AarastV3Space.x4),
            if (!dashboard.canUseProviderOperations)
              const _ProviderLifecycleNotice()
            else if (dashboard.quoteRequests.isEmpty &&
                (context.watch<ProviderOwnBookingsProvider?>()?.bookings ??
                        const [])
                    .isEmpty &&
                // D189 (1): his bookings not read are not «none yet».
                context.watch<ProviderOwnBookingsProvider?>()?.loadError ==
                    null &&
                dashboard.errorMessage == null &&
                !dashboard.isOffline)
              ProviderFirstSteps(
                dashboard: dashboard,
                onOpenProfile: () => onOpenTab(4),
              )
            else
              ..._operations(context, dashboard),
          ],
          if (dashboard.errorMessage case final error?) ...[
            const SizedBox(height: AarastV3Space.x3),
            JourneyNote(
              key: const Key('provider-home-error'),
              text: error,
              icon: LucideIcons.alertCircle,
              color: AarastV3Color.danger,
              soft: AarastV3Color.dangerSoft,
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _operations(
    BuildContext context,
    ProviderDashboardProvider dashboard,
  ) {
    final waiting = dashboard.quoteRequests
        .where((quote) => const {'SENT', 'VIEWED'}.contains(quote.status))
        .toList();
    final asked = dashboard.bookings
        .where((booking) => booking.isRequested)
        .toList();
    final now = appNow();
    final today = DateTime(now.year, now.month, now.day);
    final week =
        dashboard.bookings
            .where(
              (booking) =>
                  booking.isConfirmed &&
                  !booking.eventDate.isBefore(today) &&
                  booking.eventDate.isBefore(addPlanDays(today, 7)),
            )
            .toList()
          ..sort((a, b) => a.eventDate.compareTo(b.eventDate));
    // D189: his own weddings this week and his clients' payments due within
    // three days or late, from the bookings he took outside Aarast.
    final own = context.watch<ProviderOwnBookingsProvider?>()?.bookings ?? [];
    final ownWeek = [
      for (final booking in own)
        if (!booking.eventDate.isBefore(today) &&
            booking.eventDate.isBefore(addPlanDays(today, 7)))
          booking,
    ];
    final soon = addPlanDays(today, 3);
    final due = [
      for (final booking in own)
        if (booking.nextDueDate case final day?
            when !day.isAfter(soon) && (booking.remaining ?? 1) > 0)
          booking,
    ]..sort((a, b) => a.nextDueDate!.compareTo(b.nextDueDate!));
    final weekRows = <(DateTime, Widget)>[
      for (final booking in week)
        (
          booking.eventDate,
          _weekRow(context, booking, _quoteFor(dashboard, booking)),
        ),
      for (final booking in ownWeek)
        (booking.eventDate, _ownWeekRow(context, booking)),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    // NEW-991: an empty week said only «لا عرس مؤكد»; the next wedding
    // after it, his own or through Aarast, is what he plans for.
    final weekEnd = addPlanDays(today, 7);
    final later = <(DateTime, Widget)>[
      for (final booking in dashboard.bookings)
        if (booking.isConfirmed && !booking.eventDate.isBefore(weekEnd))
          (
            booking.eventDate,
            _weekRow(context, booking, _quoteFor(dashboard, booking)),
          ),
      for (final booking in own)
        if (!booking.eventDate.isBefore(weekEnd))
          (booking.eventDate, _ownWeekRow(context, booking)),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return [
      _WaitingHero(waiting: waiting, onAnswer: () => onOpenTab(1)),
      for (final booking in asked) ...[
        const SizedBox(height: AarastV3Space.x3),
        _BookingAsked(booking: booking, quote: _quoteFor(dashboard, booking)),
      ],
      if (due.isNotEmpty) ...[
        JourneySectionTitle(aarastText.ownHomeDue),
        JourneyList(
          children: [
            for (final booking in due) _dueRow(context, booking, today),
          ],
        ),
      ],
      JourneySectionTitle(
        'هذا الأسبوع',
        action: 'التقويم',
        onAction: () => onOpenTab(2),
      ),
      if (weekRows.isEmpty)
        JourneyBox(
          padding: const EdgeInsets.all(AarastV3Space.x3),
          child: Text(
            'لا عرس مؤكد عندك هذا الأسبوع.',
            style: JourneyType.of(
              JourneyType.body,
              color: AarastV3Color.textMuted,
            ),
          ),
        )
      else
        JourneyList(children: [for (final row in weekRows) row.$2]),
      if (weekRows.isEmpty && later.isNotEmpty) ...[
        JourneySectionTitle(aarastText.ownHomeNext),
        JourneyList(children: [later.first.$2]),
      ],
      // NEW-991: his last 30 days, the summary's own figures (p39), one
      // card that opens «أداؤك».
      if (dashboard.summary.stats case final stats?) ...[
        const SizedBox(height: AarastV3Space.x4),
        JourneyList(
          children: [
            JourneyListRow(
              key: const Key('provider-home-performance'),
              icon: LucideIcons.barChart3,
              color: AarastV3Color.primary,
              soft: AarastV3Color.primarySoft,
              title: aarastText.ownHomePerformance,
              subtitle: aarastText.ownHomePerformanceLine(
                stats.quoteRequests,
                stats.offersAccepted,
              ),
              onTap: () => context.push(AppRouter.providerPerformance),
            ),
          ],
        ),
      ],
    ];
  }

  Widget _ownWeekRow(BuildContext context, ProviderOwnBooking booking) =>
      JourneyListRow(
        key: Key('provider-home-own-${booking.id}'),
        icon: LucideIcons.calendarCheck,
        color: AarastV3Color.mint,
        soft: AarastV3Color.mintSoft,
        title: formatArabicWeekdayDayMonth(booking.eventDate),
        subtitle: factsLine([ownBookingTitle(booking), aarastText.ownByYou]),
        onTap: () => showProviderDaySheet(context, booking.eventDate),
      );

  Widget _dueRow(
    BuildContext context,
    ProviderOwnBooking booking,
    DateTime today,
  ) {
    final day = booking.nextDueDate!;
    final late = day.isBefore(today);
    final amount = booking.nextDueAmount ?? booking.remaining;
    final when = late
        ? aarastText.ownHomeLate(formatArabicDayMonth(day))
        : aarastText.ownHomeDueOn(formatArabicWeekdayDayMonth(day));
    return JourneyListRow(
      key: Key('provider-home-due-${booking.id}'),
      icon: LucideIcons.coins,
      color: late ? AarastV3Color.danger : AarastV3Color.amber,
      soft: late ? AarastV3Color.dangerSoft : AarastV3Color.amberSoft,
      title: booking.clientName,
      subtitle: amount == null
          ? when
          : aarastText.ownHomeDueRow(ownMoney(amount, booking.currency), when),
      onTap: () => showProviderDaySheet(context, booking.eventDate),
    );
  }

  static QuoteRequest? _quoteFor(
    ProviderDashboardProvider dashboard,
    MarketplaceBooking booking,
  ) {
    for (final quote in dashboard.quoteRequests) {
      if (quote.id == booking.quoteRequestId) return quote;
    }
    return null;
  }

  Widget _weekRow(
    BuildContext context,
    MarketplaceBooking booking,
    QuoteRequest? quote,
  ) {
    final name = booking.customerName?.trim().isNotEmpty == true
        ? booking.customerName!.trim()
        : quote == null
        ? 'العميل'
        : providerCustomerName(quote);
    final service = quote?.service?.title.trim() ?? '';
    return JourneyListRow(
      key: Key('provider-home-week-${booking.id}'),
      icon: LucideIcons.calendarCheck,
      color: AarastV3Color.mint,
      soft: AarastV3Color.mintSoft,
      title: formatArabicWeekdayDayMonth(booking.eventDate),
      subtitle: service.isEmpty ? 'عرس $name' : 'عرس $name · $service',
      onTap: () =>
          context.push(AppRouter.providerRequest(booking.quoteRequestId)),
    );
  }
}

/// «ينتظرونك», in the plan's hero: how many new requests wait, since when
/// the oldest and when the first ends; «الرد الحين» is its saffron tag.
/// With none waiting it says so in the same hero, the new ones' place.
class _WaitingHero extends StatelessWidget {
  const _WaitingHero({required this.waiting, required this.onAnswer});

  final List<QuoteRequest> waiting;
  final VoidCallback onAnswer;

  @override
  Widget build(BuildContext context) {
    final count = waiting.length;
    if (count == 0) {
      return const ProviderWaitingHero(
        key: Key('provider-home-none-waiting'),
        waiting: 0,
        subtitle: 'الطلبات الجديدة تصلك هنا.',
      );
    }
    final dates = [for (final quote in waiting) ?quote.createdAt]..sort();
    // B-04: the first of them to end, «ينتهي بعد 6 أيام».
    final ends = firstOfferEndsLabel([
      for (final quote in waiting) quote.expiresAt,
    ], appNow());
    final arrived = dates.isEmpty
        ? null
        : count == 1
        ? 'وصل ${providerDayLabel(dates.first)}'
        : 'أقدمها من ${providerDayLabel(dates.first)}';
    final since = factsLine([?arrived, ?ends]);
    return ProviderWaitingHero(
      key: const Key('provider-home-waiting'),
      waiting: count,
      subtitle: since.isEmpty ? null : since,
      tag: JourneyHeroTag(
        key: const Key('provider-home-answer'),
        label: 'الرد الآن',
        icon: LucideIcons.arrowLeft,
        onTap: onAnswer,
      ),
    );
  }
}

/// «محمد قبل عرضك · أكّد»: a booking request waiting for his confirmation.
/// There is no confirmation deadline, so «أكّد اليوم» is not said.
class _BookingAsked extends StatelessWidget {
  const _BookingAsked({required this.booking, required this.quote});

  final MarketplaceBooking booking;
  final QuoteRequest? quote;

  @override
  Widget build(BuildContext context) {
    final name = booking.customerName?.trim().isNotEmpty == true
        ? booking.customerName!.trim()
        : quote == null
        ? 'العميل'
        : providerCustomerName(quote!);
    void open() =>
        context.push(AppRouter.providerRequest(booking.quoteRequestId));
    return JourneyBox(
      key: Key('provider-home-booking-${booking.id}'),
      padding: const EdgeInsets.all(AarastV3Space.x3),
      child: Row(
        children: [
          const JourneyIconTile(
            icon: LucideIcons.calendarCheck,
            color: AarastV3Color.brandAccentStrong,
            soft: AarastV3Color.brandAccentSoft,
            size: AarastV3Size.mark,
          ),
          const SizedBox(width: AarastV3Space.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  // The customer may be the bride: «them» (critique ب4).
                  '${providerFirstName(name)} قبلوا عرضك',
                  style: JourneyType.of(
                    JourneyType.body,
                    weight: JourneyType.bold,
                  ),
                ),
                Text(
                  'طلب حجز ${formatArabicWeekdayDayMonth(booking.eventDate)}',
                  style: JourneyType.of(
                    JourneyType.small,
                    color: AarastV3Color.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AarastV3Space.x2),
          JourneyButton(
            key: Key('provider-home-confirm-${booking.id}'),
            label: 'تأكيد',
            background: AarastV3Color.brandAccentSoft,
            foreground: AarastV3Color.brandAccentStrong,
            onPressed: open,
          ),
        ],
      ),
    );
  }
}

/// The server refused his operations although the profile read as active
/// (its status changed meanwhile). Every other status has its own screen
/// (p08, p09, p11, p12), so this only asks for a refresh and offers support.
class _ProviderLifecycleNotice extends StatelessWidget {
  const _ProviderLifecycleNotice();

  @override
  Widget build(BuildContext context) {
    // Critique ب6, ب9: people's words, said for any provider.
    const title = 'حسابك كمزوّد موقوف الآن';
    const message = 'اسحب للأسفل لتحديث حالة حسابك.';
    return JourneyBox(
      key: const Key('provider-lifecycle-notice'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const JourneyIconTile(
                icon: LucideIcons.shieldAlert,
                color: AarastV3Color.brandAccentStrong,
                soft: AarastV3Color.brandAccentSoft,
                size: AarastV3Size.mark,
              ),
              const SizedBox(width: AarastV3Space.x3),
              Expanded(
                child: Text(
                  title,
                  style: JourneyType.of(
                    JourneyType.lead,
                    weight: JourneyType.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AarastV3Space.x2),
          Text(
            message,
            style: JourneyType.of(
              JourneyType.body,
              color: AarastV3Color.textMuted,
              height: AarastV3Line.reading,
            ),
          ),
          const SizedBox(height: AarastV3Space.x2),
          JourneyButton(
            key: const Key('provider-lifecycle-support'),
            label: 'التواصل مع الدعم',
            icon: LucideIcons.lifeBuoy,
            background: AarastV3Color.primarySoft,
            foreground: AarastV3Color.primary,
            expand: true,
            onPressed: () => context.push(AppRouter.supportFromProviderPortal),
          ),
        ],
      ),
    );
  }
}
