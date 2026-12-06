import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/arabic_count.dart';
import '../../../core/utils/offer_ends.dart';
import '../../marketplace/marketplace_api.dart'
    show MarketplaceBooking, QuoteRequest;
import '../providers/provider_dashboard_provider.dart';
import '../providers/provider_own_bookings_provider.dart';
import '../widgets/provider_calendar_parts.dart' show providerDayOf;
import '../widgets/provider_booking_sheets.dart'
    show ProviderConfirmNeedsNetwork;
import '../widgets/provider_join_parts.dart' show providerDayLabel;
import '../widgets/provider_quick_offer_sheet.dart';
import '../widgets/provider_request_cards.dart';
import '../widgets/provider_request_parts.dart';
import '../widgets/provider_waiting_hero.dart';

export 'provider_offer_screen.dart' show validateProviderOfferAmount;

/// A request with where it stands, read once per build.
typedef ProviderCase = ({
  QuoteRequest quote,
  MarketplaceBooking? booking,
  ProviderCaseState state,
});

/// Every request the provider holds, with its state.
List<ProviderCase> providerCases(ProviderDashboardProvider dashboard) => [
  for (final quote in dashboard.quoteRequests)
    () {
      final booking = providerBookingOf(quote, dashboard);
      return (
        quote: quote,
        booking: booking,
        state: providerCaseOf(quote, booking),
      );
    }(),
];

/// How many new requests wait for his answer (SENT and VIEWED): the
/// requests tab's badge, p13's «ينتظرونك» and p15's line, as drawn. The
/// bookings to confirm sit in the same list without adding to the count.
int providerWaitingCount(ProviderDashboardProvider dashboard) => dashboard
    .quoteRequests
    .where((quote) => const {'SENT', 'VIEWED'}.contains(quote.status))
    .length;

/// p15 «الطلبات» and, on its last list, p20 «انتهى». The lists are read on
/// the phone from every request the server sends (F5): new, answered,
/// booked and ended. No time left is shown (F8) and no occasion (the
/// server holds none).
class ProviderRequestsTab extends StatefulWidget {
  const ProviderRequestsTab({super.key});

  @override
  State<ProviderRequestsTab> createState() => _ProviderRequestsTabState();
}

class _ProviderRequestsTabState extends State<ProviderRequestsTab> {
  ProviderRequestTab _tab = ProviderRequestTab.fresh;

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<ProviderDashboardProvider>();
    final cases = providerCases(dashboard);
    // The list was read: before that, or after it failed, nothing is said
    // as if it were known (no «ما وصلك طلب», no empty hero).
    final known =
        dashboard.quoteRequests.isNotEmpty ||
        (!dashboard.isLoading && dashboard.errorMessage == null);
    int count(ProviderRequestTab tab) =>
        cases.where((item) => item.state.tab == tab).length;
    final waiting = providerWaitingCount(dashboard);
    final shown = _sorted(
      cases.where((item) => item.state.tab == _tab).toList(),
    );
    final offline = dashboard.isOffline;
    final updated = dashboard.lastUpdatedAt;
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
          // Rashad 2026-11-17: the hero under this line says who waits, so
          // the line names the whole, as the guests' says their count.
          JourneyTabHeader(
            title: 'الطلبات',
            status: _tab == ProviderRequestTab.ended
                ? 'ما لم يكتمل، ولماذا'
                // Not «ما وصلك طلب» before the list is read, or after it
                // could not be: the line says which.
                : !known
                ? (dashboard.isLoading
                      ? 'لحظة، نقرأ الطلبات'
                      : 'لم نتمكن من قراءة الطلبات')
                : cases.isEmpty
                ? 'لم يصلك طلب بعد'
                : arabicCount(
                    cases.length,
                    one: 'طلب واحد',
                    two: 'طلبان',
                    few: 'طلبات',
                    many: 'طلبًا',
                    other: 'طلب',
                  ),
          ),
          // Not before the list is read: «ما فيه طلب ينتظر ردك» while it
          // loads or after it failed would be untrue.
          if (known) ...[
            ProviderWaitingHero(
              key: const Key('provider-requests-hero'),
              waiting: waiting,
              subtitle: _heroLine(dashboard, waiting),
              tag: switch (_firstEnds(dashboard)) {
                final ends? => JourneyHeroTag(
                  key: const Key('provider-requests-hero-ends'),
                  label: ends,
                ),
                null => null,
              },
            ),
            const SizedBox(height: AarastV3Space.x3),
          ],
          // p43: without the network the lists are the last ones read,
          // a new offer waits on the phone, and a confirmation waits for
          // the network.
          if (offline) ...[
            const ProviderOfflineBar(),
            const SizedBox(height: AarastV3Space.x3),
          ],
          if (dashboard.droppedOffers.isNotEmpty) ...[
            ProviderDroppedOffersBox(
              key: const Key('provider-dropped-offers'),
              lines: [
                for (final dropped in dashboard.droppedOffers)
                  providerDroppedOfferLine(
                    dropped,
                    _queuedName(cases, dropped.quoteRequestId),
                  ),
              ],
              onDismiss: dashboard.dismissDroppedOffers,
            ),
            const SizedBox(height: AarastV3Space.x2),
          ],
          for (final offer in dashboard.queuedOffers) ...[
            ProviderQueuedOfferBox(
              key: Key('provider-queued-offer-${offer.quoteRequestId}'),
              name: _queuedName(cases, offer.quoteRequestId),
            ),
            const SizedBox(height: AarastV3Space.x2),
          ],
          if (offline &&
              cases.any(
                (item) => item.state == ProviderCaseState.bookingAsked,
              )) ...[
            const ProviderConfirmNeedsNetwork(),
            const SizedBox(height: AarastV3Space.x2),
          ],
          if (offline && updated != null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AarastV3Space.x1),
              child: Text(
                providerUpdatedLabel(updated),
                key: const Key('provider-requests-updated'),
                style: JourneyType.of(
                  JourneyType.small,
                  color: AarastV3Color.textMuted,
                ),
              ),
            ),
            const SizedBox(height: AarastV3Space.x3),
          ],
          // One line as drawn; a large text size wraps it, never hides one.
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tab in ProviderRequestTab.values)
                JourneyChip(
                  key: Key('provider-requests-tab-${tab.name}'),
                  // The ended list carries no count, as drawn.
                  // «جديد» carries no count: the hero right above says
                  // how many wait (the same «2» was said three times).
                  label: switch (tab) {
                    ProviderRequestTab.ended ||
                    ProviderRequestTab.fresh => tab.label,
                    _ when count(tab) > 0 => '${tab.label} ${count(tab)}',
                    _ => tab.label,
                  },
                  selected: _tab == tab,
                  onTap: () => setState(() => _tab = tab),
                ),
            ],
          ),
          const SizedBox(height: AarastV3Space.x3),
          if (shown.isEmpty)
            JourneyListState(
              phase: dashboard.isLoading && dashboard.quoteRequests.isEmpty
                  ? JourneyListPhase.loading
                  : dashboard.errorMessage != null &&
                        dashboard.quoteRequests.isEmpty
                  ? JourneyListPhase.error
                  : JourneyListPhase.empty,
              section: JourneySection.home,
              emptyIcon: JourneySection.home.icon,
              emptyTitle: switch (_tab) {
                ProviderRequestTab.fresh => 'لا طلب جديد',
                ProviderRequestTab.replied => 'لا عرض ينتظر ردًّا',
                ProviderRequestTab.booked => 'لا حجز عندك بعد',
                ProviderRequestTab.ended => 'لم ينتهِ شيء بعد',
              },
              emptyMessage: _tab == ProviderRequestTab.fresh
                  ? 'الطلبات الجديدة تصلك هنا.'
                  : null,
              onRetry: dashboard.loadDashboard,
            )
          else
            for (var index = 0; index < shown.length; index++) ...[
              if (index > 0)
                SizedBox(
                  height: _tab == ProviderRequestTab.ended
                      ? AarastV3Space.x3
                      : AarastV3Space.x2,
                ),
              _card(context, dashboard, shown[index]),
            ],
        ],
      ),
    );
  }

  Widget _card(
    BuildContext context,
    ProviderDashboardProvider dashboard,
    ProviderCase item,
  ) {
    final quote = item.quote;
    void open() => context.push(AppRouter.providerRequest(quote.id));
    if (_tab == ProviderRequestTab.ended) {
      return ProviderEndedCard(
        quote: quote,
        state: item.state,
        booking: item.booking,
        onOpen: open,
        onRenew: item.state == ProviderCaseState.offerExpired
            ? () => context.push(AppRouter.providerRequestOffer(quote.id))
            : null,
      );
    }
    final packages = item.state == ProviderCaseState.fresh
        ? providerOfferPackages(dashboard.packages, quote)
        : const <Never>[];
    // RA-BE-150: no quick reply for a day he closed or filled (the server
    // refuses the offer too).
    final askedDay = quote.eventDate;
    final dayTaken =
        askedDay != null &&
        providerDayOf(
          askedDay,
          dashboard,
          own:
              context
                  .watch<ProviderOwnBookingsProvider?>()
                  ?.onDay(askedDay)
                  .length ??
              0,
        ).takesNoMore;
    return ProviderRequestCard(
      quote: quote,
      state: item.state,
      booking: item.booking,
      onOpen: open,
      onQuickOffer: packages.isEmpty || dayTaken
          ? null
          : () => showProviderQuickOffer(context, quote, packages),
    );
  }

  /// «أقدمها من أمس», as the home says it; with none waiting, where the new
  /// ones arrive.
  static String? _heroLine(ProviderDashboardProvider dashboard, int waiting) {
    // Not the other lists' counts: the chips right under the hero say them.
    if (waiting == 0) return 'الطلبات الجديدة تصلك هنا.';
    final dates = [
      for (final quote in dashboard.quoteRequests)
        if (const {'SENT', 'VIEWED'}.contains(quote.status)) ?quote.createdAt,
    ]..sort();
    if (dates.isEmpty) return null;
    return waiting == 1
        ? 'وصل ${providerDayLabel(dates.first)}'
        : 'أقدمها من ${providerDayLabel(dates.first)}';
  }

  /// «ينتهي بعد 6 أيام»: the first new request to end (B-04).
  static String? _firstEnds(ProviderDashboardProvider dashboard) =>
      firstOfferEndsLabel([
        for (final quote in dashboard.quoteRequests)
          if (const {'SENT', 'VIEWED'}.contains(quote.status)) quote.expiresAt,
      ], appNow());

  static String _queuedName(List<ProviderCase> cases, String quoteId) {
    for (final item in cases) {
      if (item.quote.id == quoteId) {
        return providerFirstName(providerCustomerName(item.quote));
      }
    }
    return 'العميل';
  }

  /// New requests oldest first (the one waiting longest on top), then the
  /// bookings to confirm; the rest by their latest change.
  List<ProviderCase> _sorted(List<ProviderCase> items) {
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    int rank(ProviderCase item) =>
        item.state == ProviderCaseState.fresh ? 0 : 1;
    return items..sort((a, b) {
      if (_tab == ProviderRequestTab.fresh) {
        final byRank = rank(a).compareTo(rank(b));
        if (byRank != 0) return byRank;
        return (a.quote.createdAt ?? epoch).compareTo(
          b.quote.createdAt ?? epoch,
        );
      }
      if (_tab == ProviderRequestTab.booked) {
        return (a.booking?.eventDate ?? epoch).compareTo(
          b.booking?.eventDate ?? epoch,
        );
      }
      return (b.quote.updatedAt ?? epoch).compareTo(a.quote.updatedAt ?? epoch);
    });
  }
}
