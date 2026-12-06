part of 'participant_home_screen.dart';

/// «أهلًا صالح», the plan with «أنت مساعد», the bell and the account.
class _Greeting extends StatelessWidget {
  const _Greeting({
    required this.name,
    required this.planTitle,
    required this.roleTag,
    required this.voice,
    required this.unread,
    required this.onNotifications,
    required this.onProfile,
  });

  final String name;
  final String planTitle;

  /// Null while the role is not known yet (NEW-966): nothing is said of it.
  final String? roleTag;
  final _PlanVoice voice;
  final int unread;
  final VoidCallback onNotifications;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final first = greetingName(name);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AarastV3Space.x1,
        AarastV3Space.x2,
        AarastV3Space.x1,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    first.isEmpty ? 'أهلًا بك' : 'أهلًا $first',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: JourneyType.of(
                      JourneyType.pageTitle,
                      weight: JourneyType.bold,
                    ),
                  ),
                ),
                const SizedBox(height: AarastV3Space.half),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (planTitle.isNotEmpty)
                      // No «·» after it: the tag is its own pill, and on a
                      // narrow phone it goes under, leaving the dot hanging.
                      Text(
                        planTitle,
                        style: JourneyType.of(
                          JourneyType.small,
                          color: AarastV3Color.textMuted,
                        ),
                      ),
                    if (roleTag case final tag?)
                      JourneyTag(
                        key: const ValueKey('participant-role-tag'),
                        label: tag,
                        color: voice.accent,
                        soft: voice.soft,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AarastV3Space.x2),
          Stack(
            clipBehavior: Clip.none,
            children: [
              JourneyRoundButton(
                key: const ValueKey('participant-notifications'),
                icon: LucideIcons.bell,
                tooltip: unread > 0 ? 'الإشعارات، $unread جديدة' : 'الإشعارات',
                onPressed: onNotifications,
              ),
              if (unread > 0)
                PositionedDirectional(
                  top: 9,
                  end: 10,
                  child: SizedBox.square(
                    dimension: AarastV3Space.x2,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: voice.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: AarastV3Space.x2),
          Semantics(
            button: true,
            label: 'حسابي',
            onTap: onProfile,
            excludeSemantics: true,
            child: AarastPressable(
              key: const ValueKey('participant-profile'),
              onTap: onProfile,
              borderRadius: BorderRadius.circular(AarastV3Radius.card),
              // RA-MO-164: the drawn circle stays 40, the touch is 48.
              child: SizedBox.square(
                dimension: kMinInteractiveDimension,
                child: Center(
                  child: JourneyAvatar(
                    letter: first.isEmpty ? '' : first.characters.first,
                    color: AarastV3Color.brandAccentStrong,
                    size: AarastV3Size.mark,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// «96 يوم على العرس · الخميس 21 يناير», in the plan's colour.
class _CountHero extends StatelessWidget {
  const _CountHero({
    required this.date,
    required this.days,
    required this.voice,
  });

  final DateTime? date;
  final int? days;
  final _PlanVoice voice;

  @override
  Widget build(BuildContext context) {
    final day = date;
    final count = days;
    final String line;
    final String? figure;
    if (day == null || count == null) {
      line = 'الموعد لم يُحدَّد بعد';
      figure = null;
    } else if (count > 2) {
      // «7 أيام», «11 يومًا», «105 أيام»: the app's one counting rule
      // (RA-MO-63, RA-MO-67).
      line = '${arabicDayWord(count)} على العرس';
      figure = '$count';
    } else if (count == 2) {
      line = 'يومان على العرس';
      figure = null;
    } else if (count == 1) {
      line = 'العرس غدًا';
      figure = null;
    } else {
      line = 'العرس تم، ألف مبروك';
      figure = null;
    }
    final detail = day == null
        ? '${voice.verb('حين يحدّده', 'حين تحدّده')} ${voice.owner} يظهر هنا'
        : formatArabicWeekdayDayMonth(day);
    // Rashad 2026-11-18 («كل المسارات»): the owner's hero, the same look
    // and size, in the plan's own colour; it was a flat box with a smaller
    // figure. Without the five stages under it: that path and its sheet
    // belong to the owner's home, which steers by them.
    return JourneyPlanHero(
      key: const ValueKey('participant-count-hero'),
      figure: figure,
      title: line,
      subtitle: detail,
      semanticLabel: [?figure, line, detail].join(' '),
    );
  }
}

/// q18: on the day, the wedding sky with «اليوم» and «يوم العرس».
class _DayHero extends StatelessWidget {
  const _DayHero({
    required this.title,
    required this.date,
    required this.showHijri,
    required this.voice,
  });

  final String title;
  final DateTime? date;
  final bool showHijri;
  final _PlanVoice voice;

  @override
  Widget build(BuildContext context) {
    final day = date;
    final hijri = day == null || !showHijri
        ? null
        : HijriDate.fromGregorian(day);
    final line = factsLine([
      ?hijri?.dayAndMonth,
      if (day != null) formatArabicWeekday(day),
    ]);
    return Semantics(
      label: 'اليوم $title، $line',
      excludeSemantics: true,
      child: ClipRRect(
        key: const ValueKey('participant-day-hero'),
        borderRadius: BorderRadius.circular(AarastV3Radius.feature),
        // D118: four by three of the width, taller only when its words need
        // it; it was 300 on every phone.
        child: JourneyArtFrame(
          ratio: AarastV3Media.feature,
          // The real celebration photo, as on the owner's «أسبوع العرس»
          // (Rashad, 2026-11-27: the drawn sky «مش حلوه»); its middle holds
          // the bursts, and it melts into the plan's colour under the words.
          art: JourneyCelebrationSky(
            base: voice.bride ? AarastV3Color.rose : AarastV3Color.primaryDark,
            alignment: Alignment.center,
            fadeFrom: 0.62,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'اليوم',
                    style: JourneyType.of(
                      JourneyType.count,
                      weight: JourneyType.bold,
                      color: AarastV3Color.onPrimary,
                      height: AarastV3Line.numeral,
                    ),
                  ),
                  const SizedBox(width: AarastV3Space.x3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: JourneyType.of(
                            JourneyType.lead,
                            weight: JourneyType.bold,
                            color: AarastV3Color.onPrimary,
                          ),
                        ),
                        if (line.isNotEmpty)
                          Text(
                            line,
                            style: JourneyType.of(
                              JourneyType.small,
                              color: AarastV3Color.brandAccent,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const JourneyTag(
                    label: 'يوم العرس',
                    color: AarastV3Color.ink,
                    soft: AarastV3Color.saffron,
                  ),
                ],
              ),
              const SizedBox(height: AarastV3Space.x3),
              const JourneySegments(
                total: 5,
                done: 3,
                filled: AarastV3Color.onPrimary,
                current: AarastV3Color.saffron,
                empty: AarastV3Color.primaryDark,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// x06 «الخطوة الجاية»: the participant's nearest open task, finished from
/// here, with a call to the person it names when there is a number. For a
/// participant who only follows the plan (D52) it is the plan's nearest
/// open task with who does it, and nothing to press.
class _NextTaskCard extends StatelessWidget {
  const _NextTaskCard({
    required this.task,
    required this.who,
    this.heading,
    this.busy = false,
    this.onDone,
    this.onOpen,
  });

  final WeddingTask task;

  /// «الخطوة الجاية عند العريس» on a task the reader only follows; null
  /// says «الخطوة الجاية».
  final String? heading;

  /// «هذي المهمة عليك», «على صالح», or null.
  final String? who;
  final bool busy;

  /// Null when the reader may not finish it.
  final VoidCallback? onDone;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final contact = task.responsibleName?.trim() ?? '';
    final call = contact.isEmpty
        ? null
        : phoneCallUri(task.responsiblePhone ?? task.assigneePhone);
    final done = onDone;
    final who = this.who;
    return JourneyBox(
      key: ValueKey('participant-next-${task.id}'),
      padding: const EdgeInsets.all(AarastV3Space.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AarastPressable(
            onTap: onOpen,
            semanticLabel: task.title,
            borderRadius: BorderRadius.circular(AarastV3Radius.surface),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                JourneyIconTile(
                  icon: taskCategoryIcon(task.taskCategory),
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
                        '${heading ?? 'الخطوة التالية'} · ${taskWhenLabel(task)}',
                        style: JourneyType.of(
                          JourneyType.small,
                          weight: JourneyType.bold,
                          color: AarastV3Color.brandAccentStrong,
                        ),
                      ),
                      const SizedBox(height: AarastV3Space.half),
                      Text(
                        task.title,
                        style: JourneyType.of(
                          JourneyType.lead,
                          weight: JourneyType.bold,
                        ),
                      ),
                      if (who != null)
                        Text(
                          who,
                          style: JourneyType.of(
                            JourneyType.small,
                            color: AarastV3Color.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (done != null) ...[
            const SizedBox(height: AarastV3Space.x3),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                JourneyButton(
                  key: const ValueKey('participant-next-done'),
                  label: context.say('أنجزتها', 'أنجزتِها'),
                  loading: busy,
                  onPressed: done,
                ),
                if (call != null)
                  JourneyButton.quiet(
                    key: const ValueKey('participant-next-call'),
                    label: context.say('كلّم $contact', 'كلّمي $contact'),
                    onPressed: () => unawaited(launchUrl(call)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// One task in «مهامك» or «عليك اليوم».
class _TaskLine extends StatelessWidget {
  const _TaskLine({
    required this.task,
    this.onTap,
    this.subtitle,
    this.trailing,
    super.key,
  });

  final WeddingTask task;

  /// Null on a task the reader only follows (D52).
  final VoidCallback? onTap;

  /// When and who; when it is due by default.
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final guests = task.taskCategory == 'GUESTS';
    return JourneyListRow(
      icon: taskCategoryIcon(task.taskCategory),
      color: guests ? context.accent.primary : AarastV3Color.brandAccentStrong,
      soft: guests ? context.accent.primarySoft : AarastV3Color.brandAccentSoft,
      title: task.title,
      subtitle: subtitle ?? taskWhenLabel(task),
      trailing: trailing,
      onTap: onTap,
    );
  }
}

/// q12: what the owner opened or closed since this phone last looked. Told
/// on the phone, once (the server sends no notice of it).
class _ChangeCard extends StatelessWidget {
  const _ChangeCard({required this.change, required this.voice});

  final AccountContextPermissionChange change;
  final _PlanVoice voice;

  @override
  Widget build(BuildContext context) {
    final before = change.before;
    final after = change.after;
    final opened = <String>[
      if (!before.canViewMoney && after.canViewMoney)
        'المال'
      else if (!before.canManageMoney && after.canManageMoney)
        'تسجيل المال',
      if (!before.canManageTasks && after.canManageTasks) 'المهام',
      if (!before.canManageGuests && after.canManageGuests) 'الضيوف',
      if (!before.canManageProviders && after.canManageProviders) 'المزوّدين',
      if (!before.canInviteMembers && after.canInviteMembers) 'إضافة المشاركين',
      if (!before.canEditPlan && after.canEditPlan) 'تعديل بيانات الخطة',
    ];
    final closed = <String>[
      if (before.canViewMoney && !after.canViewMoney)
        'المال'
      else if (before.canManageMoney && !after.canManageMoney)
        'تسجيل المال',
      if (before.canManageTasks && !after.canManageTasks) 'المهام',
      if (before.canManageGuests && !after.canManageGuests) 'الضيوف',
      if (before.canManageProviders && !after.canManageProviders) 'المزوّدين',
      if (before.canInviteMembers && !after.canInviteMembers) 'إضافة المشاركين',
      if (before.canEditPlan && !after.canEditPlan) 'تعديل بيانات الخطة',
    ];
    final owner = voice.owner;
    // J2-20: said to the reader as who they are.
    final say = context.say;
    final private = 'المصادر والسُّلف تبقى خاصة ${voice.bride ? 'بها' : 'به'}.';
    final String title;
    final String body;
    if (opened.length == 1 && closed.isEmpty) {
      title = '$owner ${voice.verb('فتح', 'فتحت')} لك ${opened.single}';
      body = switch (opened.single) {
        'المال' when after.canManageMoney => say(
          'يمكنك الآن عرض المال وتسجيل الدفعات. $private',
          'يمكنكِ الآن عرض المال وتسجيل الدفعات. $private',
        ),
        'المال' => say(
          'يمكنك الآن عرض المال. $private',
          'يمكنكِ الآن عرض المال. $private',
        ),
        'تسجيل المال' => say(
          'يمكنك الآن تسجيل الدفعات. $private',
          'يمكنكِ الآن تسجيل الدفعات. $private',
        ),
        final section => _open(section, say),
      };
    } else if (closed.length == 1 && opened.isEmpty) {
      title = '$owner ${voice.verb('أغلق', 'أغلقت')} عنك ${closed.single}';
      body = 'ما سجّلته من قبل يبقى باسمك.';
    } else {
      title = '$owner ${voice.verb('غيّر', 'غيّرت')} صلاحياتك';
      // After «صلاحية» each name is in the genitive («صلاحية المزوّدين»).
      body = [
        if (opened.isNotEmpty) 'صارت لك صلاحية: ${opened.join('، ')}.',
        if (closed.isNotEmpty) 'ولم تعد لك صلاحية: ${closed.join('، ')}.',
      ].join(' ');
    }
    return JourneyBox(
      key: const ValueKey('participant-rights-changed'),
      color: AarastV3Color.brandAccentSoft,
      padding: const EdgeInsets.all(AarastV3Space.x4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const JourneyIconTile(
            icon: LucideIcons.key,
            color: AarastV3Color.brandAccentStrong,
            soft: AarastV3Color.paper,
            size: AarastV3Size.mark,
          ),
          const SizedBox(width: AarastV3Space.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: JourneyType.of(
                    JourneyType.lead,
                    weight: JourneyType.bold,
                  ),
                ),
                Text(
                  body,
                  style: JourneyType.of(
                    JourneyType.small,
                    color: AarastV3Color.textMuted,
                    height: AarastV3Line.reading,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _open(
    String section,
    String Function(String masculine, String feminine) say,
  ) => switch (section) {
    'إضافة المشاركين' => say(
      'يمكنك الآن إضافة مشاركين إلى الخطة من «حسابي».',
      'يمكنكِ الآن إضافة مشاركين إلى الخطة من «حسابي».',
    ),
    'تعديل بيانات الخطة' => say(
      'يمكنك الآن تعديل بيانات الخطة.',
      'يمكنكِ الآن تعديل بيانات الخطة.',
    ),
    final name => say(
      'يمكنك الآن العمل على $name، وتجدها في التبويبات أسفل الشاشة.',
      'يمكنكِ الآن العمل على $name، وتجدينها في التبويبات أسفل الشاشة.',
    ),
  };
}
