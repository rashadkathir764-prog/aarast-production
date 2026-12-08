import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/utils/currency_label.dart';
import '../../../core/utils/facts_line.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../../../core/l10n/aarast_text.dart';
import '../data/provider_own_bookings.dart';
import '../providers/provider_dashboard_provider.dart';
import '../providers/provider_own_bookings_provider.dart';
import '../widgets/provider_day_sheet.dart';
import '../widgets/provider_own_booking_card.dart'
    show ProviderOwnLoadNote, ownMoney, showProviderOwnBookingSheet;
import '../widgets/provider_own_words.dart';
import '../widgets/provider_request_parts.dart' show providerMoneyLabel;

/// p47 «حساباتك» (B-18, D41): a month of his confirmed bookings and what
/// their customers recorded in their money: «وصلك» (paid) and «باقي لك»
/// (left), each currency on its own line, then each booking with what is
/// left on it. Read only: the customer records every payment and the app
/// moves no money, so there is no «ذكّره», no deposit and no confirmation.
class ProviderLedgerScreen extends StatefulWidget {
  const ProviderLedgerScreen({this.now, super.key});

  /// The clock the month starts from (tests).
  final DateTime? now;

  @override
  State<ProviderLedgerScreen> createState() => _ProviderLedgerScreenState();
}

class _ProviderLedgerScreenState extends State<ProviderLedgerScreen> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final now = widget.now ?? appNow();
    _month = DateTime(now.year, now.month);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    await Future.wait([
      context.read<ProviderDashboardProvider>().loadLedger(_month),
      ?context.read<ProviderOwnBookingsProvider?>()?.load(),
    ]);
  }

  void _move(int months) {
    setState(() => _month = DateTime(_month.year, _month.month + months));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<ProviderDashboardProvider>();
    final ledger = dashboard.ledgerOf(_month);
    final error = dashboard.ledgerError;
    final text = aarastText;
    // D189: his own account now leads it: the bookings he took outside
    // Aarast and what he received on them. The couples' part stays theirs.
    final own = context.watch<ProviderOwnBookingsProvider?>();
    // D189 (2): his whole record: money received on a cancelled booking is
    // still money he received, and nothing more is owed on it.
    final ownAll = own?.record ?? const <ProviderOwnBooking>[];
    bool inMonth(ProviderOwnBooking booking) =>
        booking.eventDate.year == _month.year &&
        booking.eventDate.month == _month.month;
    final ownMonth = [
      for (final booking in ownAll)
        if (inMonth(booking)) booking,
    ];
    // Money still owed in the other months, so the month's rows are not
    // said twice.
    final owed = [
      for (final booking in ownAll)
        if (!inMonth(booking) && (booking.remaining ?? 0) > 0) booking,
    ];
    // D195 (3): each currency's received and left stand alone, never summed
    // across currencies nor converted.
    final ownTotals = ownTotalsByCurrency(ownMonth);
    return AarastScreenFrame(
      backgroundColor: AarastV3Color.canvas,
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: AarastV3Density.pageInsets,
          children: [
            JourneySubHeader(
              title: own == null ? 'ما سجّله العرسان لك' : text.ownLedgerTitle,
              subtitle: own == null
                  ? '${arabicMonthName(_month.month)} ${_month.year} · من حجوزاتك المؤكدة'
                  : text.ownLedgerSub(
                      '${arabicMonthName(_month.month)} ${_month.year}',
                    ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  key: const Key('provider-ledger-previous'),
                  tooltip: 'الشهر السابق',
                  icon: const Icon(LucideIcons.chevronRight),
                  onPressed: () => _move(-1),
                ),
                IconButton(
                  key: const Key('provider-ledger-next'),
                  tooltip: 'الشهر التالي',
                  icon: const Icon(LucideIcons.chevronLeft),
                  onPressed: () => _move(1),
                ),
              ],
            ),
            if (own != null) ...[
              JourneySectionTitle(text.ownLedgerMine),
              if (own.loadError != null && !own.hasLoaded)
                // D189 (1): not read is not «nothing this month».
                const ProviderOwnLoadNote()
              else if (ownMonth.isEmpty)
                JourneyBox(
                  key: const Key('provider-ledger-own-empty'),
                  child: Text(
                    text.ownLedgerNoneMine,
                    style: JourneyType.of(JourneyType.body),
                  ),
                )
              else ...[
                Column(
                  key: const Key('provider-ledger-own-total'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final total in ownTotals) ...[
                      JourneyBox(
                        key: Key('provider-ledger-own-total-${total.currency}'),
                        color: AarastV3Color.primary,
                        child: Row(
                          children: [
                            Expanded(
                              child: _Figure(
                                label: text.ownReceived,
                                value: ownMoney(total.received, total.currency),
                                color: AarastV3Color.onPrimary,
                              ),
                            ),
                            Expanded(
                              child: _Figure(
                                label: text.ownRemaining,
                                value: ownMoney(total.left, total.currency),
                                color: AarastV3Color.brandAccentSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AarastV3Space.x2),
                    ],
                  ],
                ),
                if (ownTotals.length > 1) ...[
                  Text(
                    text.ownLedgerEachCurrency,
                    key: const Key('provider-ledger-own-each-currency'),
                    style: JourneyType.of(
                      JourneyType.caption,
                      color: AarastV3Color.textMuted,
                    ),
                  ),
                  const SizedBox(height: AarastV3Space.x2),
                ],
                JourneyList(
                  children: [
                    for (final booking in ownMonth) _ownRow(context, booking),
                  ],
                ),
              ],
              if (owed.isNotEmpty) ...[
                JourneySectionTitle(text.ownLedgerOwed),
                JourneyList(
                  children: [
                    for (final booking in owed)
                      _ownRow(context, booking, owedLine: true),
                  ],
                ),
              ],
              JourneySectionTitle(text.ownLedgerCouples),
            ],
            if (ledger == null && error == null)
              // Critique ط3: the kit's loading rows, not the old skeleton.
              const JourneyListState(
                phase: JourneyListPhase.loading,
                section: JourneySection.providers,
              )
            else if (ledger == null)
              JourneyNote(
                key: const Key('provider-ledger-error'),
                text: error!,
                icon: LucideIcons.wifiOff,
              )
            else if (ledger.bookings.isEmpty)
              JourneyBox(
                key: const Key('provider-ledger-empty'),
                child: Text(
                  'لا حجز مؤكد عندك في هذا الشهر.',
                  style: JourneyType.of(JourneyType.body),
                ),
              )
            else ...[
              for (final total in ledger.totals) ...[
                JourneyBox(
                  key: Key('provider-ledger-total-${total.currency}'),
                  color: AarastV3Color.primary,
                  child: Row(
                    children: [
                      Expanded(
                        child: _Figure(
                          label: 'وصلك',
                          value: providerMoneyLabel(total.paid, total.currency),
                          color: AarastV3Color.onPrimary,
                        ),
                      ),
                      Expanded(
                        child: _Figure(
                          label: 'الباقي لك',
                          value: providerMoneyLabel(total.left, total.currency),
                          color: AarastV3Color.brandAccentSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AarastV3Space.x2),
              ],
              if (ledger.totals.length > 1)
                Text(
                  'كل عملة على حدة.',
                  style: JourneyType.of(
                    JourneyType.caption,
                    color: AarastV3Color.textMuted,
                  ),
                ),
              const SizedBox(height: AarastV3Space.x2),
              const JourneySectionTitle('حجوزات الشهر'),
              JourneyList(
                children: [
                  for (final booking in ledger.bookings)
                    JourneyListRow(
                      key: Key('provider-ledger-booking-${booking.bookingId}'),
                      icon: LucideIcons.calendarCheck,
                      color: AarastV3Color.primary,
                      soft: AarastV3Color.primarySoft,
                      title: booking.customerName ?? 'حجز',
                      subtitle: factsLine([
                        formatArabicWeekdayDayMonth(booking.eventDate),
                        if (booking.money case final money?)
                          'الباقي ${providerMoneyLabel(money.left, money.currency)}'
                        else
                          'لا اتفاق مسجّل',
                      ]),
                      onTap: () => context.push(
                        AppRouter.providerRequest(booking.quoteRequestId),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: AarastV3Space.x3),
            const JourneyNote(
              key: Key('provider-ledger-note'),
              text:
                  'هذا ما سجّله العرسان في حساباتهم. التطبيق لا يستلم مالًا ولا يحوّله.',
              icon: LucideIcons.bookOpen,
            ),
          ],
        ),
      ),
    );
  }
}

Widget _ownRow(
  BuildContext context,
  ProviderOwnBooking booking, {
  bool owedLine = false,
}) {
  final date = formatArabicWeekdayDayMonth(booking.eventDate);
  final left = booking.remaining;
  return JourneyListRow(
    key: Key(
      owedLine
          ? 'provider-ledger-owed-${booking.id}'
          : 'provider-ledger-own-${booking.id}',
    ),
    icon: LucideIcons.bookmark,
    color: AarastV3Color.primary,
    soft: AarastV3Color.primarySoft,
    title: ownBookingTitle(booking),
    subtitle: booking.isCancelled
        ? '${aarastText.ownCancelledBadge} · $date'
        : left == null
        ? aarastText.ownLedgerNoPrice(date)
        : aarastText.ownLedgerOwedRow(date, ownMoney(left, booking.currency)),
    // A cancelled booking left its day: it opens alone, to read.
    onTap: () => booking.isCancelled
        ? showProviderOwnBookingSheet(context, booking.id)
        : showProviderDaySheet(context, booking.eventDate),
  );
}

/// D195 (3): what he received and what is left on [bookings], one total per
/// currency (the product's order: rials, Saudi rials, dollars, then any
/// other), never one figure across two currencies.
List<({String currency, int received, int left})> ownTotalsByCurrency(
  Iterable<ProviderOwnBooking> bookings,
) {
  final received = <String, int>{};
  final left = <String, int>{};
  for (final booking in bookings) {
    final code = booking.currency;
    received[code] = (received[code] ?? 0) + booking.received;
    left[code] = (left[code] ?? 0) + (booking.remaining ?? 0);
  }
  final order = [for (final (code, _) in weddingCurrencyOptions) code];
  int rank(String code) {
    final at = order.indexOf(code);
    return at < 0 ? order.length : at;
  }

  final codes = received.keys.toList()
    ..sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      return byRank != 0 ? byRank : a.compareTo(b);
    });
  return [
    for (final code in codes)
      (currency: code, received: received[code]!, left: left[code]!),
  ];
}

class _Figure extends StatelessWidget {
  const _Figure({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: JourneyType.of(
          JourneyType.small,
          color: AarastV3Color.onPrimary,
        ),
      ),
      const SizedBox(height: AarastV3Space.x1),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          value,
          style: JourneyType.of(
            JourneyType.lead,
            weight: JourneyType.bold,
            color: color,
          ),
        ),
      ),
    ],
  );
}
