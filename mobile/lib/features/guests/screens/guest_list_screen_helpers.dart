part of 'guest_list_screen.dart';

const _allGroups = '*';
const _noGroup = '';

/// What the page lists under its header (RA-MO-16): fixed [widgets], then
/// the guest [rows], which the page builds only as they scroll in, so every
/// name of a list of hundreds is reached by scrolling.
class _ListPart {
  const _ListPart(
    this.widgets, [
    this.rows = const [],
    this.duplicates = const {},
    this.replyOf,
  ]);

  final List<Widget> widgets;
  final List<Guest> rows;
  final Set<String> duplicates;

  /// D116: a row's answer to the occasion the list follows, when it is not
  /// the wedding; null rows say the wedding's.
  final _ReplyOf? replyOf;
}

/// A guest's state as a row says it.
typedef _ReplyOf = GuestStateLook? Function(Guest guest);

/// D177: the overview's two tabs.
enum _GuestTab { people, groups }

/// The states a list's guests can be narrowed to. D177 (G8): the drawing's
/// four first, «لم يردّوا» being who an invitation reached and «بلا دعوة»
/// who none did; then today's two the drawing leaves past its edge.
enum _ReplyFilter { all, confirmed, pending, notTold, declined, noPhone }

extension on _ReplyFilter {
  /// D177: whether [guest], standing [standing] with the occasion the
  /// people follow, is under this state.
  bool admits(Guest guest, OccasionStanding standing) => switch (this) {
    _ReplyFilter.all => true,
    _ReplyFilter.confirmed => standing.isConfirmed,
    _ReplyFilter.declined => standing == OccasionStanding.declined,
    _ReplyFilter.pending =>
      !standing.isConfirmed &&
          standing != OccasionStanding.declined &&
          standing != OccasionStanding.notTold,
    _ReplyFilter.notTold => standing == OccasionStanding.notTold,
    // A number the owner keeps (D80) is not a missing one.
    _ReplyFilter.noPhone => guest.missesPhone,
  };

  String labelFor(GuestWords words, BuildContext context) => switch (this) {
    _ReplyFilter.all => 'الكل',
    _ReplyFilter.confirmed => context.text.guestsConfirmedPresence(
      words.profile.plan('groom', 'bride'),
    ),
    _ReplyFilter.pending => words.pending,
    _ReplyFilter.notTold => words.noInvitation,
    _ReplyFilter.declined => words.declined,
    _ReplyFilter.noPhone => 'بدون رقم',
  };

  /// The colour of the state the chip narrows to, as the rows say it.
  Color? get dot => switch (this) {
    _ReplyFilter.confirmed => AarastV3Color.mint,
    _ReplyFilter.pending => AarastV3Color.amber,
    _ReplyFilter.notTold => AarastV3Color.danger,
    _ReplyFilter.declined => AarastV3Color.textMuted,
    _ReplyFilter.all || _ReplyFilter.noPhone => null,
  };
}

List<Guest> _filtered(List<Guest> guests, _ReplyFilter filter) {
  return switch (filter) {
    _ReplyFilter.all => guests,
    _ReplyFilter.confirmed => guests.where((g) => g.isConfirmed).toList(),
    _ReplyFilter.pending =>
      guests.where((g) => g.isPending && g.everTold).toList(),
    _ReplyFilter.notTold =>
      guests.where((g) => g.isPending && !g.everTold).toList(),
    _ReplyFilter.declined => guests.where((g) => g.isDeclined).toList(),
    // A number the owner keeps (D80) is not a missing one.
    _ReplyFilter.noPhone => guests.where((g) => g.missesPhone).toList(),
  };
}

/// What the page derives from one version of the plan's guests and groups,
/// worked out once and kept until the provider replaces either list
/// (RA-MO-363): the index, the summary, each group's guests and their
/// counts, and the last search.
class _Derived {
  _Derived(this.index, this.groups);

  final GuestListIndex index;
  final List<GuestGroup> groups;

  bool holds(GuestListIndex other, List<GuestGroup> otherGroups) =>
      identical(index, other) && identical(groups, otherGroups);

  late final GuestSummary summary = GuestSummary.fromGuests(
    weddingPlanId: index.weddingPlanId,
    guests: index.guests,
    groups: groups,
  );

  /// The guests of each group by name; [_noGroup] holds those in none (or
  /// in a group since removed), [_allGroups] everyone.
  late final Map<String, List<Guest>> _byGroup = () {
    final known = {for (final group in groups) group.id};
    final byGroup = <String, List<Guest>>{_allGroups: index.sorted};
    for (final guest in index.sorted) {
      final id = guest.groupId;
      final key = id != null && known.contains(id) ? id : _noGroup;
      (byGroup[key] ??= []).add(guest);
    }
    return byGroup;
  }();

  List<Guest> inGroup(String key) => _byGroup[key] ?? const [];

  final _counts = <String, Map<_ReplyFilter, int>>{};
  final _visible = <(String, _ReplyFilter), List<Guest>>{};

  /// Each answer chip's count in [group].
  Map<_ReplyFilter, int> countsIn(String group) => _counts[group] ??= {
    for (final filter in _ReplyFilter.values)
      filter: _filtered(inGroup(group), filter).length,
  };

  /// [group]'s guests under [filter], by name.
  List<Guest> visibleIn(String group, _ReplyFilter filter) =>
      _visible[(group, filter)] ??= _filtered(inGroup(group), filter);

  String? _query;
  List<Guest> _found = const [];

  /// The guests [query] finds, by name.
  List<Guest> search(String query) {
    if (_query != query) {
      _query = query;
      _found = index.search(query);
    }
    return _found;
  }
}

/// «124 ضيفًا». A helper (D80) starts the plan's list, not their own.
/// Critique ض2 (Rashad 2026-11-17): who confirmed, who has not answered and
/// who no invitation reached are the card's, right under this line; here
/// only how many there are, the word agreeing with its count (ض1).
String _statusLine(
  GuestSummary summary,
  GuestWords words, {
  required bool helps,
}) {
  if (summary.totalGuests == 0) {
    return '${words.profile.say('ابدأ', 'ابدئي')} بقائمة '
        '${helps ? words.guests : words.yourGuests}';
  }
  return words.count(summary.totalGuests);
}

/// The empty plan said to a helper (D80): the list is the plan's, so it does
/// not say «لم تضف أحدًا».
String _emptyPlanLine(BuildContext context) =>
    'لا ${context.planWord('ضيوف', 'ضيفات')} في القائمة بعد';

/// «آخر تحديث قبل 20 دقيقة».
String _lastUpdate(DateTime at) {
  final minutes = appNow().difference(at).inMinutes;
  if (minutes < 1) return 'آخر تحديث الآن';
  if (minutes < 60) {
    return 'آخر تحديث قبل ${arabicCount(minutes, one: 'دقيقة', two: 'دقيقتين', few: 'دقائق', many: 'دقيقة')}';
  }
  final hours = minutes ~/ 60;
  if (hours < 24) {
    return 'آخر تحديث قبل ${arabicCount(hours, one: 'ساعة', two: 'ساعتين', few: 'ساعات', many: 'ساعة')}';
  }
  return 'آخر تحديث قبل ${arabicDays(hours ~/ 24)}';
}

/// A family (group) with how many of its guests confirmed.
class _GroupRow extends StatelessWidget {
  const _GroupRow({
    required this.name,
    required this.guests,
    required this.onTap,
    this.icon = LucideIcons.users,
    this.isConfirmed,
    super.key,
  });

  final String name;
  final List<Guest> guests;
  final VoidCallback onTap;
  final IconData icon;

  /// D116: whether a guest is coming to the occasion followed; the wedding's
  /// answer when not given.
  final bool Function(Guest guest)? isConfirmed;

  @override
  Widget build(BuildContext context) {
    final confirmed = isConfirmed ?? (Guest guest) => guest.isConfirmed;
    final yes = guests.where(confirmed).length;
    final all = guests.length;
    final words = GuestWords.of(context);
    return Semantics(
      button: true,
      label: '$name، ${words.profile.plan('أكّد', 'أكّدت')} $yes من $all',
      onTap: onTap,
      excludeSemantics: true,
      child: AarastPressable(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AarastV3Space.x3),
          child: Row(
            children: [
              JourneyIconTile(
                icon: icon,
                color: context.accent.primary,
                soft: context.accent.primarySoft,
                size: AarastV3Size.mark,
              ),
              const SizedBox(width: AarastV3Space.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: JourneyType.of(
                        JourneyType.body,
                        weight: JourneyType.bold,
                      ),
                    ),
                    const SizedBox(height: AarastV3Space.x1),
                    JourneyBar(
                      value: all == 0 ? 0 : yes / all,
                      color: context.accent.primary,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AarastV3Space.x3),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // UI-02: one form for a share, «86 من 124».
                  Text(
                    context.text.guestsShareOf(yes, all),
                    style: JourneyType.of(
                      JourneyType.body,
                      weight: JourneyType.bold,
                    ),
                  ),
                  Text(
                    words.confirmed,
                    style: JourneyType.of(
                      JourneyType.caption,
                      color: AarastV3Color.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// D177 (G1): «الضيوف», and in the place of the round search button a white
/// field that says how many there are, the search mark at its far end;
/// pressing it opens the search. «+» floats over the tab (D33); [add] is the
/// header's own only where no shell floats one.
class _GuestsHeader extends StatelessWidget {
  const _GuestsHeader({
    required this.title,
    required this.count,
    required this.searchLabel,
    required this.onSearch,
    this.add,
  });

  final String title;

  /// «5 ضيوف».
  final String count;

  /// What a screen reader says the field does.
  final String searchLabel;
  final VoidCallback onSearch;
  final Widget? add;

  /// The least a field takes beside the title: its count, its mark and its
  /// padding. With less, it takes the line under the title.
  static const _fieldMin = AarastV3Size.touch * 3;

  @override
  Widget build(BuildContext context) {
    final titleStyle = JourneyType.of(
      JourneyType.hero,
      weight: JourneyType.bold,
    );
    final heading = Semantics(
      header: true,
      child: Text(title, style: titleStyle),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: title, style: titleStyle),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final titleWidth = painter.width;
        painter.dispose();
        final addWidth = add == null
            ? 0
            : AarastV3Size.touch + AarastV3Space.x2;
        final beside =
            constraints.maxWidth - titleWidth - AarastV3Space.x3 - addWidth >=
            _fieldMin;
        final field = _field();
        if (beside) {
          return Row(
            children: [
              heading,
              const SizedBox(width: AarastV3Space.x3),
              Expanded(child: field),
              if (add case final plus?) ...[
                const SizedBox(width: AarastV3Space.x2),
                plus,
              ],
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: heading),
                ?add,
              ],
            ),
            const SizedBox(height: AarastV3Space.x2),
            field,
          ],
        );
      },
    );
  }

  Widget _field() {
    return Semantics(
      button: true,
      label: '$searchLabel، $count',
      onTap: onSearch,
      excludeSemantics: true,
      child: AarastPressable(
        key: const ValueKey('guests-search'),
        onTap: onSearch,
        borderRadius: BorderRadius.circular(AarastV3Radius.pill),
        child: Container(
          constraints: const BoxConstraints(minHeight: AarastV3Size.touch),
          padding: const EdgeInsets.symmetric(horizontal: AarastV3Space.x4),
          decoration: BoxDecoration(
            color: AarastV3Color.paper,
            borderRadius: BorderRadius.circular(AarastV3Radius.pill),
            border: Border.all(
              color: AarastV3Color.line,
              width: AarastV3Space.hair,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  count,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: JourneyType.of(
                    JourneyType.body,
                    color: AarastV3Color.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: AarastV3Space.x2),
              const Icon(
                LucideIcons.search,
                size: AarastV3Icon.md,
                color: AarastV3Color.ink,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// D177 (G7): «الأشخاص (n) | المجموعات (n)», each half the row, the chosen
/// one in the plan's colour over its line.
class _GuestTabs extends StatelessWidget {
  const _GuestTabs({
    required this.people,
    required this.groups,
    required this.selected,
    required this.onSelected,
  });

  final String people;
  final String groups;
  final _GuestTab selected;
  final ValueChanged<_GuestTab> onSelected;

  @override
  Widget build(BuildContext context) {
    Widget tab(_GuestTab which, String label) {
      final chosen = which == selected;
      final color = chosen ? context.accent.primary : AarastV3Color.textMuted;
      return Expanded(
        child: Semantics(
          button: true,
          selected: chosen,
          label: label,
          onTap: () => onSelected(which),
          excludeSemantics: true,
          child: AarastPressable(
            key: ValueKey('guests-tab-${which.name}'),
            onTap: () => onSelected(which),
            child: Container(
              constraints: const BoxConstraints(minHeight: AarastV3Size.touch),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(
                horizontal: AarastV3Space.x2,
                vertical: AarastV3Space.x2,
              ),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: chosen ? color : AarastV3Color.line,
                    width: chosen ? AarastV3Space.half : AarastV3Space.hair,
                  ),
                ),
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: JourneyType.of(
                  JourneyType.body,
                  weight: JourneyType.bold,
                  color: color,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      key: const ValueKey('guests-tabs'),
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [tab(_GuestTab.people, people), tab(_GuestTab.groups, groups)],
    );
  }
}

/// D177 (G7): the groups tab: the way to the groups sheet, then «كل
/// الضيوف», each named group and «بدون مجموعة», as the overview listed them.
class _GroupsTab extends StatelessWidget {
  const _GroupsTab({
    required this.invited,
    required this.groups,
    required this.ungrouped,
    required this.isConfirmed,
    required this.onManage,
    required this.onOpen,
  });

  /// The guests of the occasion followed.
  final List<Guest> invited;

  /// The named groups' rows.
  final List<Widget> groups;

  /// The occasion's guests in no group.
  final List<Guest> ungrouped;
  final bool Function(Guest guest) isConfirmed;
  final VoidCallback onManage;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: JourneyTextAction(
            key: const ValueKey('guests-groups-manage'),
            label: context.text.guestsGroupsManage(context.gender),
            icon: LucideIcons.settings2,
            color: context.accent.primary,
            onPressed: onManage,
          ),
        ),
        JourneyBox(
          padding: EdgeInsets.zero,
          child: JourneyList(
            children: [
              _GroupRow(
                key: const ValueKey('guest-group-all'),
                name: GuestWords.of(context).allGuests,
                guests: invited,
                isConfirmed: isConfirmed,
                icon: LucideIcons.users,
                onTap: () => onOpen(_allGroups),
              ),
              ...groups,
              if (ungrouped.isNotEmpty && groups.isNotEmpty)
                _GroupRow(
                  key: const ValueKey('guest-group-none'),
                  name: guestNoGroupLabel,
                  guests: ungrouped,
                  isConfirmed: isConfirmed,
                  icon: LucideIcons.userX,
                  onTap: () => onOpen(_noGroup),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The state chips with each one's count and its state's colour (D177).
class _ReplyChips extends StatelessWidget {
  const _ReplyChips({
    required this.counts,
    required this.selected,
    required this.onSelected,
  });

  final Map<_ReplyFilter, int> counts;
  final _ReplyFilter selected;
  final ValueChanged<_ReplyFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final words = GuestWords.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final filter in _ReplyFilter.values) ...[
            JourneyChip(
              key: ValueKey('guest-filter-${filter.name}'),
              label:
                  '${filter.labelFor(words, context)} (${counts[filter] ?? 0})',
              dot: filter.dot,
              selected: selected == filter,
              selectedColor: context.accent.primary,
              onTap: () => onSelected(filter),
            ),
            const SizedBox(width: AarastV3Space.x2),
          ],
        ],
      ),
    );
  }
}

/// x21 «من ستدعو؟»: the first guests from the contacts, a pasted list, or
/// one by one.
class _FirstGuests extends StatelessWidget {
  const _FirstGuests({
    required this.emptyLine,
    required this.onContacts,
    required this.onPaste,
    required this.onOne,
  });

  /// «لم تضف أحدًا بعد» on the owner's list, the plan's empty list to a
  /// helper.
  final String emptyLine;

  /// Null where the device has no address book (web, desktop).
  final VoidCallback? onContacts;
  final VoidCallback onPaste;
  final VoidCallback onOne;

  @override
  Widget build(BuildContext context) {
    Widget icon(IconData data) => Container(
      width: AarastV3Size.mark,
      height: AarastV3Size.mark,
      decoration: BoxDecoration(
        color: context.accent.primarySoft,
        borderRadius: BorderRadius.circular(AarastV3Radius.surface),
      ),
      child: Icon(data, color: context.accent.primary),
    );
    return Column(
      key: const ValueKey('guests-first'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AarastV3Space.x2),
        Text(
          context.say(AarastV3Copy.firstGuestTitle, 'من ستدعين؟'),
          style: JourneyType.of(
            JourneyType.pageTitle,
            weight: JourneyType.bold,
          ),
        ),
        const SizedBox(height: AarastV3Space.x1),
        Text(
          '$emptyLine.',
          style: JourneyType.of(
            JourneyType.body,
            color: AarastV3Color.textMuted,
          ),
        ),
        const SizedBox(height: AarastV3Space.x4),
        if (onContacts case final contacts?) ...[
          JourneyChoiceCard(
            key: const ValueKey('guests-first-contacts'),
            choosable: false,
            title: 'من جهات الاتصال',
            subtitle: context.say(
              'تختار من تدعو، ونعلّم لك المكرر',
              'تختارين من تدعين، ونعلّم لك المكرر',
            ),
            leading: icon(LucideIcons.contact),
            onTap: contacts,
          ),
          const SizedBox(height: AarastV3Space.x2),
        ],
        JourneyChoiceCard(
          key: const ValueKey('guests-first-paste'),
          choosable: false,
          title: context.say('الصق قائمة', 'الصقي قائمة'),
          subtitle: context.planWord(
            'اسم في كل سطر، ورقمه إن كان عندك',
            'اسم في كل سطر، ورقمها إن كان عندك',
          ),
          leading: icon(LucideIcons.clipboardList),
          onTap: onPaste,
        ),
        const SizedBox(height: AarastV3Space.x2),
        JourneyChoiceCard(
          key: const ValueKey('guests-first-one'),
          choosable: false,
          title: context.planWord('ضيف واحد', 'ضيفة واحدة'),
          subtitle: context.planWord(
            'اسمه ورقمه وعدد مرافقيه',
            'اسمها ورقمها وعدد مرافقاتها',
          ),
          leading: icon(LucideIcons.userPlus),
          onTap: onOne,
        ),
      ],
    );
  }
}
