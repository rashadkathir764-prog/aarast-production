import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/widgets/aarast_ui.dart' show AarastScreenFrame;
import '../../../core/l10n/aarast_text.dart';
import '../../../core/preferences/device_preferences.dart';
import '../../../core/utils/arabic_count.dart';
import '../../../core/utils/facts_line.dart';
import '../../../core/widgets/aarast_pressable.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../providers/provider_dashboard_provider.dart';
import '../providers/provider_own_bookings_provider.dart';
import '../widgets/provider_calendar_parts.dart';
import '../widgets/provider_day_sheet.dart';
import '../widgets/provider_own_booking_card.dart' show ProviderOwnLoadNote;

/// p28 «التقويم»: his month at day level. A day is booked, waiting for his
/// confirmation, closed or free (F9, F11); the drawn «باقي N», the teams
/// and the freshness note need a capacity the server does not hold (D-2,
/// B-20, B-25). His bookings taken outside Aarast (D189) take their days
/// like confirmed ones. A day opens p29; «أقفل أيام» picks free days and
/// closes them together.
class ProviderCalendarTab extends StatefulWidget {
  const ProviderCalendarTab({this.onBack, super.key});

  /// Opened on its own (D189: his own bookings while the market is closed
  /// to him), it leads with a way back.
  final VoidCallback? onBack;

  @override
  State<ProviderCalendarTab> createState() => _ProviderCalendarTabState();
}

class _ProviderCalendarTabState extends State<ProviderCalendarTab> {
  late DateTime _month = DateTime(providerToday().year, providerToday().month);

  /// Null outside the picking; the days picked to close inside it.
  Set<DateTime>? _picking;
  bool _closing = false;

  /// He looks back as far as he likes: his own bookings of past days are
  /// his record (D189 (9)); a past day still cannot be closed.
  static const _monthsAhead = 36;

  @override
  void initState() {
    super.initState();
    // D189: his own bookings take their days beside Aarast's.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProviderOwnBookingsProvider?>()?.load();
    });
  }

  Future<void> _refresh(ProviderDashboardProvider dashboard) async {
    await Future.wait([
      dashboard.loadDashboard(),
      ?context.read<ProviderOwnBookingsProvider?>()?.load(),
    ]);
  }

  ProviderDay _dayOf(
    DateTime day,
    ProviderDashboardProvider dashboard,
    ProviderOwnBookingsProvider? own,
  ) => providerDayOf(day, dashboard, own: own?.onDay(day) ?? const []);

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<ProviderDashboardProvider>();
    final own = context.watch<ProviderOwnBookingsProvider?>();
    final showHijri = context.watch<DevicePreferences?>()?.showHijri ?? true;
    final today = providerToday();
    final last = DateTime(today.year, today.month + _monthsAhead);
    final hijri = showHijri ? providerHijriMonthsLabel(_month) : null;
    final picking = _picking;
    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            color: AarastV3Color.primary,
            onRefresh: () => _refresh(dashboard),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AarastV3Space.x4,
                AarastV3Space.x2,
                AarastV3Space.x4,
                AarastV3Space.x4,
              ),
              children: [
                JourneyTabHeader(
                  title: 'التقويم',
                  // The month is named under the hero, in its own bar (owner,
                  // 2026-12-09): beside round arrows the two calendars broke
                  // over three lines at 320.
                  status: picking != null ? 'اختر الأيام التي تغلقها' : '',
                  actions: [
                    if (widget.onBack != null)
                      JourneyRoundButton(
                        key: const Key('provider-calendar-back'),
                        icon: LucideIcons.arrowRight,
                        tooltip: aarastText.providersBack,
                        onPressed: widget.onBack,
                      ),
                  ],
                ),
                // While picking, the grid comes up to the header: the
                // hero's counts wait until the days are closed.
                // Not before the bookings are read, or after they could not
                // be: «ما فيه عرس مؤكد» would be untrue.
                if (picking == null &&
                    (dashboard.bookings.isNotEmpty ||
                        (!dashboard.isLoading &&
                            dashboard.errorMessage == null))) ...[
                  _MonthHero(
                    month: _month,
                    today: today,
                    dayOf: (day) => _dayOf(day, dashboard, own),
                  ),
                  const SizedBox(height: AarastV3Space.x3),
                ],
                _MonthBar(
                  month: _month,
                  hijri: hijri,
                  onPrevious: () => _move(-1),
                  onNext: _month.isBefore(last) ? () => _move(1) : null,
                ),
                const SizedBox(height: AarastV3Space.x2),
                // D189 (1): his bookings not read: the grid's free days may
                // be his, so it says so before it is read as free.
                const ProviderOwnLoadNote(),
                // Owner 2026-12-09: a month is turned by swiping, as a
                // page. In Arabic the next month lies to the left, so a
                // finger drawn to the right brings it in.
                GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragEnd: (details) {
                    final speed = details.primaryVelocity ?? 0;
                    if (speed.abs() < _swipeSpeed) return;
                    if (speed > 0 && _month.isBefore(last)) _move(1);
                    if (speed < 0) _move(-1);
                  },
                  child: AnimatedSwitcher(
                    duration: AarastV3Motion.standard,
                    transitionBuilder: (child, animation) {
                      final incoming =
                          child.key == ValueKey(_month.toIso8601String());
                      final from = incoming
                          ? Offset(_direction > 0 ? -0.12 : 0.12, 0)
                          : Offset.zero;
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween(
                            begin: from,
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.topCenter,
                      children: [...previous, ?current],
                    ),
                    child: ProviderMonthGrid(
                      key: ValueKey(_month.toIso8601String()),
                      month: _month,
                      today: today,
                      dayOf: (day) => _dayOf(day, dashboard, own),
                      selected: picking ?? const {},
                      onDay: (day) => _onDay(day, dashboard, own),
                    ),
                  ),
                ),
                const SizedBox(height: AarastV3Space.x2),
                ProviderCalendarLegend(
                  capacity: dashboard.profile?.dailyBookingCapacity ?? 1,
                ),
                if (dashboard.errorMessage case final error?) ...[
                  const SizedBox(height: AarastV3Space.x3),
                  JourneyNote(
                    key: const Key('provider-calendar-error'),
                    text: error,
                    icon: LucideIcons.alertCircle,
                    color: AarastV3Color.danger,
                    soft: AarastV3Color.dangerSoft,
                  ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          // The bottom bar floats over the tab; its height is in the
          // bottom padding the frame gives the body.
          padding: EdgeInsets.fromLTRB(
            AarastV3Space.x5,
            AarastV3Space.x2,
            AarastV3Space.x5,
            AarastV3Space.x3 + MediaQuery.paddingOf(context).bottom,
          ),
          // Closing days is the market's: only an active profile does it.
          child: !dashboard.canUseProviderOperations
              ? const SizedBox.shrink()
              : picking == null
              ? JourneyButton(
                  key: const Key('provider-calendar-close-days'),
                  label: 'أغلق أيامًا',
                  background: AarastV3Color.paper,
                  foreground: AarastV3Color.primary,
                  expand: true,
                  onPressed: () => setState(() => _picking = {}),
                )
              : JourneyButtonPair(
                  start: JourneyButton(
                    key: const Key('provider-calendar-close-picked'),
                    label: picking.isEmpty
                        ? 'أغلق'
                        : 'أغلق ${arabicDays(picking.length)}',
                    icon: LucideIcons.calendarX,
                    expand: true,
                    loading: _closing,
                    onPressed: picking.isEmpty
                        ? null
                        : () => _closePicked(dashboard),
                  ),
                  end: JourneyButton(
                    key: const Key('provider-calendar-cancel-pick'),
                    label: 'إلغاء',
                    background: AarastV3Color.paper,
                    foreground: AarastV3Color.textMuted,
                    expand: true,
                    onPressed: _closing
                        ? null
                        : () => setState(() => _picking = null),
                  ),
                ),
        ),
      ],
    );
  }

  /// Which way the last turn went: the new month slides in from its side.
  int _direction = 1;

  /// A flick, not a slow drag that began as a scroll.
  static const _swipeSpeed = 250.0;

  void _move(int months) => setState(() {
    _direction = months;
    _month = DateTime(_month.year, _month.month + months);
  });

  void _onDay(
    DateTime day,
    ProviderDashboardProvider dashboard,
    ProviderOwnBookingsProvider? own,
  ) {
    final picking = _picking;
    if (picking == null) {
      showProviderDaySheet(context, day);
      return;
    }
    // Only a day he can close: from today, not closed already, no booking
    // holding it.
    if (day.isBefore(providerToday())) return;
    final info = _dayOf(day, dashboard, own);
    if (info.closed || info.confirmed.isNotEmpty || info.own > 0) return;
    setState(() {
      final picked = picking.where((d) => providerSameDay(d, day));
      if (picked.isEmpty) {
        picking.add(day);
      } else {
        picking.remove(picked.first);
      }
    });
  }

  Future<void> _closePicked(ProviderDashboardProvider dashboard) async {
    final days = [...?_picking]..sort();
    setState(() => _closing = true);
    var closed = 0;
    for (final day in days) {
      if (!await dashboard.blockDate(day)) break;
      closed++;
    }
    if (!mounted) return;
    setState(() {
      _closing = false;
      _picking = closed == days.length ? null : {...days.skip(closed)};
    });
    if (closed == days.length) {
      AarastToast.showSuccess(context, 'أغلقت ${arabicDays(closed)}.');
    } else {
      AarastToast.showError(
        context,
        dashboard.errorMessage ?? 'لم نتمكن من إغلاق كل الأيام.',
      );
    }
  }
}

/// Rashad 2026-11-17: the calendar wears the plan's hero, the home's own
/// look and size. The month shown in the header: its confirmed weddings as
/// the big figure, the free days still ahead under them, and the bookings
/// waiting for his confirmation as the saffron tag. Each count comes from
/// the same days the grid draws ([providerDayOf]).
class _MonthHero extends StatelessWidget {
  const _MonthHero({
    required this.month,
    required this.today,
    required this.dayOf,
  });

  final DateTime month;
  final DateTime today;
  final ProviderDay Function(DateTime day) dayOf;

  @override
  Widget build(BuildContext context) {
    final count = DateTime(month.year, month.month + 1, 0).day;
    var weddings = 0;
    var asked = 0;
    var free = 0;
    for (var date = 1; date <= count; date++) {
      final day = DateTime(month.year, month.month, date);
      final info = dayOf(day);
      weddings += info.confirmed.length + info.own;
      asked += info.asked.length;
      if (!day.isBefore(today) && info.state == ProviderDayState.free) free++;
    }
    final title = switch (weddings) {
      0 => 'لا عرس مؤكد',
      1 => 'عرس واحد مؤكد',
      2 => 'عرسان مؤكدان',
      _ => arabicCountWord(
        weddings,
        one: 'عرس مؤكد',
        two: 'عرسان مؤكدان',
        few: 'أعراس مؤكدة',
        many: 'عرسًا مؤكدًا',
        other: 'عرس مؤكد',
      ),
    };
    // Not «باقي»: the drawn «باقي N» is a day's capacity left, which the
    // server does not hold (D-2), and the calendar never says it.
    final subtitle = switch (free) {
      0 => 'لا يوم متاح أمامك',
      1 => 'يوم واحد متاح أمامك',
      2 => 'يومان متاحان أمامك',
      _ =>
        '${arabicCount(free, one: 'يوم متاح', two: 'يومان متاحان', few: 'أيام متاحة', many: 'يومًا متاحًا')} أمامك',
    };
    return JourneyPlanHero(
      key: const Key('provider-calendar-hero'),
      figure: weddings > 2 ? '$weddings' : null,
      figureKey: const ValueKey('provider-calendar-figure'),
      title: title,
      subtitle: subtitle,
      tag: asked == 0
          ? null
          : JourneyHeroTag(
              key: const Key('provider-calendar-hero-asked'),
              label: switch (asked) {
                1 => 'حجز ينتظر تأكيدك',
                2 => 'حجزان ينتظران تأكيدك',
                // Review 2026-11-18: the counted word, as for one and two.
                _ => arabicCount(
                  asked,
                  one: 'حجز ينتظر تأكيدك',
                  two: 'حجزان ينتظران تأكيدك',
                  few: 'حجوزات تنتظر تأكيدك',
                  many: 'حجزًا ينتظر تأكيدك',
                ),
              },
            ),
      semanticLabel: [
        if (weddings > 2) '$weddings $title' else title,
        subtitle,
      ].join('، '),
    );
  }
}

/// D189 (owner, 2026-12-08): his calendar on its own, for a profile the
/// market is closed to (in review, sent back, suspended): he records the
/// bookings he takes outside Aarast, their payments and receipts.
class ProviderOwnCalendarScreen extends StatelessWidget {
  const ProviderOwnCalendarScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const ProviderOwnCalendarScreen()),
  );

  @override
  Widget build(BuildContext context) => AarastScreenFrame(
    backgroundColor: AarastV3Color.canvas,
    child: ProviderCalendarTab(onBack: () => Navigator.of(context).maybePop()),
  );
}

/// The way to [ProviderOwnCalendarScreen] from a state screen, when his
/// state lets him keep his own records.
class ProviderOwnRecordsEntry extends StatelessWidget {
  const ProviderOwnRecordsEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final dashboard = context.watch<ProviderDashboardProvider?>();
    if (dashboard == null ||
        !dashboard.canKeepOwnRecords ||
        context.watch<ProviderOwnBookingsProvider?>() == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: AarastV3Space.x2),
      child: JourneyButton(
        key: const Key('provider-own-records-entry'),
        label: aarastText.ownLedgerMine,
        icon: LucideIcons.calendarCheck,
        background: AarastV3Color.paper,
        foreground: AarastV3Color.primary,
        expand: true,
        onPressed: () => ProviderOwnCalendarScreen.open(context),
      ),
    );
  }
}

/// The month shown, under the hero (owner, 2026-12-09): its Gregorian name
/// and the Hijri months it crosses, centred between two quiet arrows. The
/// arrows stay for a person who does not swipe and for a screen reader.
class _MonthBar extends StatelessWidget {
  const _MonthBar({
    required this.month,
    required this.hijri,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime month;
  final String? hijri;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    Widget arrow(Key key, IconData icon, String tip, VoidCallback? onTap) =>
        AarastPressable(
          key: key,
          onTap: onTap,
          semanticLabel: tip,
          borderRadius: BorderRadius.circular(AarastV3Radius.pill),
          child: SizedBox.square(
            dimension: AarastV3Size.touch,
            child: Icon(
              icon,
              size: AarastV3Icon.md,
              color: onTap == null
                  ? AarastV3Color.lineStrong
                  : AarastV3Color.primary,
            ),
          ),
        );
    return Row(
      key: const Key('provider-calendar-month'),
      children: [
        arrow(
          const Key('provider-calendar-previous'),
          LucideIcons.chevronRight,
          'الشهر السابق',
          onPrevious,
        ),
        Expanded(
          child: Column(
            children: [
              Text(
                factsLine([providerMonthLabel(month)]),
                textAlign: TextAlign.center,
                style: JourneyType.of(
                  JourneyType.lead,
                  weight: JourneyType.bold,
                ),
              ),
              if (hijri case final hijri?)
                Text(
                  factsLine([hijri]),
                  textAlign: TextAlign.center,
                  style: JourneyType.of(
                    JourneyType.small,
                    color: AarastV3Color.textMuted,
                  ),
                ),
            ],
          ),
        ),
        arrow(
          const Key('provider-calendar-next'),
          LucideIcons.chevronLeft,
          'الشهر التالي',
          onNext,
        ),
      ],
    );
  }
}
