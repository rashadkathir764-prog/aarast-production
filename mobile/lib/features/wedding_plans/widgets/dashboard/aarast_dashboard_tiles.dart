part of 'aarast_dashboard_view.dart';

/// Tasks, guests and providers, with the server's counts and what each count
/// is of. All three wear the plan's one colour (D68); they do not take a
/// colour per section.
class _JourneyHomeTiles extends StatelessWidget {
  const _JourneyHomeTiles({
    required this.summary,
    required this.onOpenTasks,
    required this.onOpenGuests,
    required this.onOpenProviders,
  });

  final DashboardSummary summary;
  final VoidCallback onOpenTasks;
  final VoidCallback onOpenGuests;
  final VoidCallback onOpenProviders;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    // The word after a count of three and more, alike for few and many.
    const late = 'متأخرة';
    const today = 'اليوم';
    final tasksNote = s.overdueTasks > 0
        ? (
            // Counted, not «1 متأخرة», in the tasks screen's own words.
            arabicCount(
              s.overdueTasks,
              one: 'واحدة متأخرة',
              two: 'اثنتان متأخرتان',
              few: late,
              many: late,
            ),
            AarastV3Color.danger,
          )
        : s.todayTasks > 0
        ? (
            arabicCount(
              s.todayTasks,
              one: 'واحدة اليوم',
              two: 'اثنتان اليوم',
              few: today,
              many: today,
            ),
            context.accent.primary,
          )
        : null;
    // D116: «لم يردّوا» is who an invitation reached; a guest none reached
    // is «بلا دعوة», as the guests tab says (the home called them both «لم
    // يردّوا», a fresh plan's one uninvited guest too).
    final guestsNote = s.guestsAwaitingReply > 0
        ? (
            '${s.guestsAwaitingReply} ${context.say('لم يردّوا', 'لم يرددن')}',
            context.accent.primary,
          )
        : s.guestsNotInvited > 0
        ? (
            aarastText.homeGuestsNotInvited(s.guestsNotInvited),
            context.accent.primary,
          )
        : null;
    // D205: a plan whose items take no provider keeps the bare count.
    final services = switch (s.providerItems) {
      final items? when items.total > 0 => items,
      _ => null,
    };
    final providersNote = s.receivedQuotes > 0
        ? (
            arabicCount(
              s.receivedQuotes,
              one: 'عرض ينتظرك',
              two: 'عرضان ينتظرانك',
              few: 'عروض تنتظرك',
              many: 'عرضًا تنتظرك',
            ),
            context.accent.primary,
          )
        : null;
    const divider = VerticalDivider(
      width: AarastV3Space.x2,
      thickness: AarastV3Space.hair,
      color: AarastV3Color.line,
    );
    return JourneyBox(
      borderColor: AarastV3Color.line,
      borderWidth: AarastV3Space.hair,
      padding: const EdgeInsets.symmetric(
        horizontal: AarastV3Space.x2,
        vertical: AarastV3Space.x3,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _HomeTile(
                key: const ValueKey('aarast-dashboard-tile-tasks'),
                label: 'المهام',
                icon: LucideIcons.listChecks,
                color: context.accent.primary,
                soft: context.accent.primarySoft,
                value: s.completedTasks,
                of: s.totalTasks == 0
                    ? 'لا مهام بعد'
                    : 'من ${arabicCount(s.totalTasks, one: 'مهمة واحدة', two: 'مهمتين', few: 'مهام', many: 'مهمة')}',
                note: tasksNote,
                progress: s.totalTasks == 0
                    ? null
                    : s.completedTasks / s.totalTasks,
                onTap: onOpenTasks,
              ),
            ),
            divider,
            Expanded(
              child: _HomeTile(
                key: const ValueKey('aarast-dashboard-tile-guests'),
                label: JourneySection.guests.labelOf(context),
                icon: LucideIcons.users,
                color: context.accent.primary,
                soft: context.accent.primarySoft,
                value: s.confirmedGuests,
                of: s.guestCount == 0
                    ? context.planWord('لا ضيوف بعد', 'لا ضيفات بعد')
                    // The guests are the plan's (D43), as the week card
                    // says them, not the reader's.
                    : '${context.planWord('أكّدوا', 'أكّدن')} من ${s.guestCount}',
                note: guestsNote,
                progress: s.guestCount == 0
                    ? null
                    : s.confirmedGuests / s.guestCount,
                onTap: onOpenGuests,
              ),
            ),
            divider,
            Expanded(
              child: _HomeTile(
                key: const ValueKey('aarast-dashboard-tile-providers'),
                label: 'المزوّدون',
                icon: LucideIcons.store,
                color: context.accent.primary,
                soft: context.accent.primarySoft,
                // D60: the server's one count, the board's «محجوز N» too.
                // D205 (NEW-981): of the items that take a provider, «4 من
                // 7» with its arc, as the tasks and the guests say theirs.
                value: services?.booked ?? s.bookedServices.count,
                // Its two neighbours say «لا مهام بعد» and «لا ضيوف بعد» at
                // zero; this one left a bare «0 محجوز», a number that looks
                // like data and tells nothing.
                of: (services?.booked ?? s.bookedServices.count) == 0
                    ? context.say('لم تحجز أحدًا بعد', 'لم تحجزي أحدًا بعد')
                    : services == null
                    ? 'محجوز'
                    : 'محجوز من ${services.total}',
                note: providersNote,
                progress: services == null
                    ? null
                    : services.booked / services.total,
                onTap: onOpenProviders,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeTile extends StatelessWidget {
  const _HomeTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.soft,
    required this.value,
    required this.of,
    required this.note,
    required this.progress,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color soft;
  final int value;
  final String of;
  final (String, Color)? note;
  final double? progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label، $value $of${note == null ? '' : '، ${note!.$1}'}',
      onTap: onTap,
      excludeSemantics: true,
      child: AarastPressable(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AarastV3Radius.control),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AarastV3Space.x1),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: AarastV3Icon.sm, color: color),
                  const SizedBox(width: AarastV3Space.x1),
                  // The section's name shrinks a little before it is cut:
                  // «الضيو…» named nothing.
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: JourneyType.of(
                          JourneyType.small,
                          weight: JourneyType.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AarastV3Space.x2),
              // The share done as an arch, the count inside it. Without a
              // share (no total yet) the arch is its empty track: Rashad
              // (2026-11-17) wants the three tiles alike, over critique ر3.
              SizedBox(
                width: _archWidth,
                height: _archHeight,
                child: CustomPaint(
                  painter: _ArchPainter(
                    value: progress?.clamp(0.0, 1.0),
                    color: color,
                  ),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: MediaQuery.withNoTextScaling(
                      child: Text(
                        '$value',
                        style: JourneyType.of(
                          JourneyType.pageTitle,
                          weight: JourneyType.bold,
                          height: AarastV3Line.numeral,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AarastV3Space.x1),
              Text(
                of,
                textAlign: TextAlign.center,
                style: JourneyType.of(
                  JourneyType.small,
                  color: AarastV3Color.textMuted,
                ),
              ),
              if (note != null)
                Text(
                  note!.$1,
                  textAlign: TextAlign.center,
                  style: JourneyType.of(
                    JourneyType.caption,
                    weight: JourneyType.bold,
                    color: note!.$2,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The arch a tile's count sits in: a half circle, 64 by 36, its line 5.
const _archWidth = AarastV3Space.x16;
const _archHeight = AarastV3Space.x8 + AarastV3Space.x1;
const _archStroke = AarastV3Space.x1 + AarastV3Space.hair;

/// A half circle read from the right, like the text: the track, then the
/// share done over it.
class _ArchPainter extends CustomPainter {
  const _ArchPainter({required this.value, required this.color});

  final double? value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width / 2 - _archStroke / 2;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height - _archStroke / 2),
      radius: radius,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _archStroke
      ..strokeCap = StrokeCap.round
      ..color = AarastV3Color.line;
    // From the right end (angle 0) over the top to the left end.
    canvas.drawArc(rect, 0, -math.pi, false, paint);
    final share = value;
    if (share != null && share > 0) {
      canvas.drawArc(rect, 0, -math.pi * share, false, paint..color = color);
    }
  }

  @override
  bool shouldRepaint(_ArchPainter old) =>
      old.value != value || old.color != color;
}

/// «بعدها»: the server's other important items, after the next step.
class _JourneyAfterwards extends StatelessWidget {
  const _JourneyAfterwards({
    required this.items,
    required this.onOpen,
    required this.now,
  });

  final List<DashboardImportantItem> items;
  final ValueChanged<DashboardImportantItem> onOpen;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('aarast-dashboard-afterwards'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const JourneySectionTitle('بعدها'),
        JourneyList(
          children: [
            for (final item in items)
              JourneyListRow(
                icon: _iconForItem(item.type),
                color: context.accent.primary,
                soft: context.accent.primarySoft,
                title: item.title,
                subtitle: item.subtitle,
                subtitleColor: _dashboardItemOverdue(item, now: now)
                    ? AarastV3Color.danger
                    : AarastV3Color.textMuted,
                trailing: const Icon(
                  LucideIcons.chevronLeft,
                  size: AarastV3Icon.md,
                  color: AarastV3Color.textFaint,
                ),
                onTap: () => onOpen(item),
              ),
          ],
        ),
      ],
    );
  }

  static IconData _iconForItem(String type) {
    final t = type.toUpperCase();
    if (t.contains('PAYMENT') || t.contains('COST') || t.contains('BUDGET')) {
      return LucideIcons.wallet;
    }
    if (t.contains('TASK')) return LucideIcons.listChecks;
    if (t.contains('QUOTE') ||
        t.contains('PROVIDER') ||
        t.contains('BOOKING')) {
      return LucideIcons.store;
    }
    if (t.contains('GUEST')) return LucideIcons.users;
    return LucideIcons.sparkles;
  }
}

/// UX-004: a server item whose day has passed, by today in Sana'a as the
/// server counts (D11). Its line is said in [AarastV3Color.danger], as the
/// money and the tasks say an overdue line; the words say it too.
bool _dashboardItemOverdue(
  DashboardImportantItem? item, {
  required DateTime now,
}) {
  final due = item?.dueDate;
  return due != null && daysUntilPlanDay(due, now: now) < 0;
}
