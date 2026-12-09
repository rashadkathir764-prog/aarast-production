import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/utils/currency_label.dart';
import '../../../core/utils/money_formatters.dart';
import '../../../core/utils/name_letter.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../../finance/finance_api.dart' show FinanceProvider;
import '../models/contribution_history.dart';
import '../models/shared_member.dart';
import '../providers/contribution_history_provider.dart';
import '../providers/sharing_provider.dart';

/// x20 «وش سوّى المشاركين»: what each participant did in the plan, newest
/// first, by day, with «الكل / المال / المهام / الضيوف»
/// (`GET P/contributions?section=`). The owner's own actions are not
/// recorded, so they are not shown. A participant opening it reads only
/// their own history, «اللي سجّلته». Rows are frozen history: nothing here
/// opens or edits the live item.
class ContributionHistoryScreen extends StatefulWidget {
  const ContributionHistoryScreen({required this.weddingPlanId, super.key});

  final String weddingPlanId;

  @override
  State<ContributionHistoryScreen> createState() =>
      _ContributionHistoryScreenState();
}

/// NEW-995: the guests' chip is named by the plan's side, as its tab.
List<(String label, String? section)> _filters(JourneyProfile plan) => [
  ('الكل', null),
  ('المال', 'MONEY'),
  ('المهام', 'TASKS'),
  (plan.guestsSection, 'GUESTS'),
];

class _ContributionHistoryScreenState extends State<ContributionHistoryScreen> {
  /// Null until the plan's access is known.
  bool? _isOwner;
  List<ContributionActor> _actors = const [];
  String? _section;
  bool _accessFailed = false;

  /// RA-MO-279: «المال» is a filter for a reader who sees the money only.
  bool _seesMoney = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void didUpdateWidget(covariant ContributionHistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.weddingPlanId != widget.weddingPlanId) {
      _isOwner = null;
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  /// Who is reading decides whose history: the owner reads each current
  /// participant by id; a participant reads their own.
  Future<void> _load() async {
    if (!mounted) return;
    final planId = widget.weddingPlanId;
    final sharing = context.read<SharingProvider>();
    final history = context.read<ContributionHistoryProvider>();
    setState(() => _accessFailed = false);
    final accessLoaded = await sharing.loadAccess(planId);
    if (!mounted || planId != widget.weddingPlanId) return;
    if (!accessLoaded) {
      setState(() => _accessFailed = true);
      return;
    }
    final isOwner = sharing.access.isOwner;
    var actors = const <ContributionActor>[];
    if (isOwner) {
      await sharing.loadMembers(planId);
      if (!mounted || planId != widget.weddingPlanId) return;
      if (sharing.errorMessage != null || sharing.authGateKind != null) {
        setState(() => _accessFailed = true);
        return;
      }
      actors = [
        for (final member in sharing.members)
          if (!member.isOwner)
            ContributionActor(
              userId: member.userId,
              name: _memberName(member),
              feminine: member.speaksFeminine,
            ),
      ];
    }
    setState(() {
      _isOwner = isOwner;
      _actors = actors;
      _seesMoney = isOwner || sharing.access.canViewMoney;
    });
    await history.load(
      planId,
      section: _section,
      actors: isOwner ? actors : null,
    );
  }

  Future<void> _filter(String? section) async {
    if (_section == section || _isOwner == null) return;
    setState(() => _section = section);
    await context.read<ContributionHistoryProvider>().load(
      widget.weddingPlanId,
      section: section,
      actors: _isOwner! ? _actors : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final history = context.watch<ContributionHistoryProvider>();
    final owner = _isOwner ?? true;
    return AarastScreenFrame(
      key: const Key('contribution-history-screen'),
      backgroundColor: AarastV3Color.canvas,
      child: RefreshIndicator(
        color: context.accent.primary,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AarastV3Density.pageInsets,
          children: [
            JourneySubHeader(
              title: owner ? 'ما فعله المشاركون' : 'ما سجّلته',
              subtitle: owner
                  ? 'كل ما فعله المشاركون في خطتك'
                  : 'كل ما سجّلته في الخطة يبقى باسمك',
              onBack: () =>
                  context.canPop() ? context.pop() : context.go(AppRouter.home),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (label, section) in _filters(
                    context.journeyProfile,
                  ))
                    if (section != 'MONEY' || _seesMoney) ...[
                      JourneyChip(
                        key: ValueKey('history-filter-${section ?? 'ALL'}'),
                        label: label,
                        selected: _section == section,
                        onTap: () => _filter(section),
                      ),
                      const SizedBox(width: AarastV3Space.x2),
                    ],
                ],
              ),
            ),
            ..._body(history, owner),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(ContributionHistoryProvider history, bool owner) {
    if (_accessFailed) {
      return [
        const SizedBox(height: AarastV3Space.x3),
        JourneyListState(
          phase: JourneyListPhase.error,
          section: JourneySection.home,
          onRetry: _load,
        ),
      ];
    }
    final rows = history.activities;
    if (_isOwner == null || (history.isLoading && rows.isEmpty)) {
      return const [
        SizedBox(height: AarastV3Space.x3),
        JourneyListState(
          phase: JourneyListPhase.loading,
          section: JourneySection.home,
        ),
      ];
    }
    if (history.errorMessage != null && rows.isEmpty) {
      return [
        const SizedBox(height: AarastV3Space.x3),
        JourneyListState(
          phase: JourneyListPhase.error,
          section: JourneySection.home,
          onRetry: _load,
        ),
      ];
    }
    if (rows.isEmpty) {
      return [
        const SizedBox(height: AarastV3Space.x3),
        JourneyListState(
          phase: JourneyListPhase.empty,
          section: JourneySection.home,
          emptyIcon: LucideIcons.history,
          emptyTitle: owner ? 'لم يفعل أحد شيئًا بعد' : 'لم تسجّل شيئًا بعد',
          emptyMessage: owner
              ? 'حين يضيف مشارك مهمة أو ضيفًا أو دفعة، تظهر هنا باسمه.'
              : context.say(
                  'حين تضيف مهمة أو ضيفًا أو دفعة، تبقى هنا باسمك.',
                  'حين تضيفين مهمة أو ضيفًا أو دفعة، تبقى هنا باسمك.',
                ),
        ),
      ];
    }

    final colors = <String, Color>{
      for (var i = 0; i < _actors.length; i++)
        _actors[i].userId: JourneyAvatar.paletteAt(context, i),
    };
    // UX-002: the rows come in the order they were recorded (the paging
    // order), and each is said under the day it was done. A row done offline
    // and recorded weeks later came first, under its old day, above the days
    // after it. They are read by the day they were done, newest first.
    final byDay = [...rows]
      ..sort((a, b) {
        final byTime = _when(b.event).compareTo(_when(a.event));
        if (byTime != 0) return byTime;
        final byRecord = b.event.capturedAt.compareTo(a.event.capturedAt);
        return byRecord != 0 ? byRecord : b.event.id.compareTo(a.event.id);
      });
    final days = <DateTime, List<ContributionActivity>>{};
    for (final row in byDay) {
      final at = _when(row.event);
      days.putIfAbsent(DateTime(at.year, at.month, at.day), () => []).add(row);
    }
    final coverage = history.coverageStartsAt;
    final showMore =
        history.hasMore ||
        history.isLoadingMore ||
        history.requiresReload ||
        history.loadMoreError != null;
    return [
      for (final entry in days.entries) ...[
        JourneySectionTitle(_dayLabel(entry.key)),
        JourneyList(
          children: [
            for (final row in entry.value)
              _ActivityRow(
                activity: row,
                color: colors[row.actor?.userId] ?? context.accent.primary,
              ),
          ],
        ),
      ],
      if (history.loadMoreError != null) ...[
        const SizedBox(height: AarastV3Space.x3),
        JourneyNote(
          icon: LucideIcons.alertCircle,
          color: AarastV3Color.danger,
          soft: AarastV3Color.dangerSoft,
          text: history.loadMoreError!,
        ),
      ],
      if (showMore) ...[
        const SizedBox(height: AarastV3Space.x3),
        JourneyButton.quiet(
          key: const Key('contribution-history-load-more'),
          label: history.requiresReload
              ? context.say('حدّث من البداية', 'حدّثي من البداية')
              : 'ما قبلها',
          icon: history.requiresReload
              ? LucideIcons.refreshCw
              : LucideIcons.chevronsDown,
          expand: true,
          loading: history.isLoadingMore,
          onPressed: history.requiresReload ? _load : history.loadMore,
        ),
      ],
      if (coverage != null) ...[
        const SizedBox(height: AarastV3Space.x3),
        Text(
          'السجل يبدأ من ${formatArabicCompactDate(coverage.toLocal())}',
          textAlign: TextAlign.center,
          style: JourneyType.of(
            JourneyType.caption,
            color: AarastV3Color.textFaint,
          ),
        ),
      ],
    ];
  }
}

String _memberName(SharedMember member) {
  final name = member.user?.name.trim();
  if (name != null && name.isNotEmpty) return name;
  return member.directionalDisplayName;
}

DateTime _when(ContributionHistoryEvent event) =>
    (event.occurredAt ?? event.capturedAt).toLocal();

String _dayLabel(DateTime day) {
  final now = appNow();
  final today = DateTime(now.year, now.month, now.day);
  final days = today.difference(day).inDays;
  if (days == 0) return 'اليوم';
  if (days == 1) return 'أمس';
  return formatArabicDayMonth(day);
}

/// NEW-993: the hour of an entry in the app's one set of words
/// ([arabicClock]); it read «12:00 الليل» beside the provider's «مساءً».
@visibleForTesting
String historyClock(DateTime at) => arabicClock(at);

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.activity, required this.color});

  final ContributionActivity activity;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final event = activity.event;
    final actor = activity.actor;
    final self = actor == null;
    final who = self ? context.say('أنت', 'أنتِ') : actor.name;
    final what = activityLine(
      event,
      self: self,
      feminine: actor?.feminine ?? false,
      brideGuests: context.journeyProfile.isBride,
      shownAmount: context.watch<FinanceProvider?>()?.shownAmount ?? _asIs,
    );
    final at = _when(event);
    return Semantics(
      container: true,
      label: '$who $what، ${historyClock(at)}',
      excludeSemantics: true,
      child: Padding(
        padding: AarastV3Density.chipInsets,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The reader's own history is all theirs: the same «أ» on
            // every line said nothing, so the mark shows only beside a name.
            if (!self) ...[
              JourneyAvatar(
                letter: nameLetter(who, empty: 'م'),
                color: color,
                size: AarastV3Size.mark,
              ),
              const SizedBox(width: AarastV3Space.x3),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$who ',
                          style: JourneyType.of(
                            JourneyType.body,
                            weight: JourneyType.bold,
                          ),
                        ),
                        TextSpan(
                          text: what,
                          style: JourneyType.of(JourneyType.body),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    historyClock(at),
                    style: JourneyType.of(
                      JourneyType.caption,
                      color: AarastV3Color.textFaint,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AarastV3Space.x2),
            Icon(
              _icon(event),
              size: AarastV3Icon.sm,
              color: AarastV3Color.textFaint,
            ),
          ],
        ),
      ),
    );
  }
}

IconData _icon(ContributionHistoryEvent event) {
  return switch (event.action) {
    'PAYMENT_REVERSED' => LucideIcons.refreshCw,
    'COMPLETED' => LucideIcons.checkCircle2,
    'INVITED' => LucideIcons.userPlus,
    'MEMBER_LEFT' => LucideIcons.logOut,
    _ => switch (event.section) {
      'MONEY' => LucideIcons.wallet,
      'TASKS' => LucideIcons.listChecks,
      'GUESTS' => LucideIcons.users,
      'PROVIDERS' => LucideIcons.store,
      'MEMBERS' => LucideIcons.userCheck,
      _ => LucideIcons.clipboardList,
    },
  };
}

/// What a row says after the name, from the frozen snapshot: «سجّل دفعة
/// الغداء 200,000 ر.ي», «خلّص «استلم البدلة»». [self] speaks to the reader
/// («سجّلت»); [feminine] speaks of a woman («العروسة سجّلت»); [brideGuests]
/// names a guest of the bride's plan «الضيفة».
@visibleForTesting
/// [shownAmount] applies «أخفِ المبالغ» (G17) to the amount in the line.
String activityLine(
  ContributionHistoryEvent event, {
  required bool self,
  bool feminine = false,
  bool brideGuests = false,
  String Function(String text) shownAmount = _asIs,
}) {
  final s = event.snapshot;
  String? text(String key) {
    final value = s[key];
    return value is String && value.trim().isNotEmpty ? value.trim() : null;
  }

  final subjectName = event.subjectName?.trim();
  final title =
      text('title') ??
      (subjectName == null || subjectName.isEmpty ? null : subjectName) ??
      text('displayName') ??
      text('groupDisplayName') ??
      text('providerDisplayLabel') ??
      text('categoryLabel');
  final amountValue = s['amount'] ?? s['paidAmount'] ?? s['totalAmount'];
  final amount = amountValue is num
      ? shownAmount(
          stripMoneyDirectionalityMarks(
            formatFullMoney(
              amountValue,
              currencyCode: text('currency') ?? defaultCurrencyCode,
            ),
          ),
        )
      : null;
  // The reader's own form is the woman's unless it differs («أضفت»).
  String verb(String he, String she, [String? you]) =>
      self ? (you ?? she) : (feminine ? she : he);
  final isTask = event.entityType.startsWith('TASK');
  final shownTitle = title == null ? null : (isTask ? '«$title»' : title);
  final kind = switch (event.entityType) {
    'TASK' => 'مهمة',
    'TASK_CHECKLIST_ITEM' => 'بند',
    // NEW-994: the bride's guests are women (D43): «أضافت الضيفة أسماء».
    'GUEST' => brideGuests ? 'الضيفة' : 'الضيف',
    'GUEST_GROUP' => 'مجموعة',
    'COST_PAYMENT' => 'دفعة',
    'PAYMENT_SCHEDULE' => 'موعد دفعة',
    'WEDDING_COST' || 'MONEY_ITEM' => 'تكلفة',
    'BUDGET_CATEGORY' => 'بند ميزانية',
    'QUOTE_REQUEST' => 'طلب عرض من',
    'PROVIDER_ITEM' || 'PLAN_PROVIDER_LINK' => 'المزوّد',
    'PLAN_INVITE' || 'MEMBER_ITEM' => 'مشارك',
    _ => null,
  };
  // «دفعة التصوير» already says what it is: «سجّل دفعة دفعة التصوير» said
  // it twice.
  final noun = kind != null && title != null && title.startsWith(kind)
      ? null
      : kind;
  String withTitle(String action) {
    final parts = [action, ?noun, ?shownTitle, ?amount];
    return parts.join(' ');
  }

  final done = verb('أنجز', 'أنجزت');
  return switch (event.action) {
    'COMPLETED' when shownTitle != null => '$done $shownTitle',
    'COMPLETED' => withTitle(done),
    'CREATED' => withTitle(verb('أضاف', 'أضافت', 'أضفت')),
    'UPDATED' => withTitle(verb('عدّل', 'عدّلت')),
    'DELETED' => withTitle(verb('حذف', 'حذفت')),
    // «تكلّف بـ مهمة» read as a form; the task is now on them.
    'ASSIGNED' => [
      verb('أُسندت إليه', 'أُسندت إليها', 'أُسندت إليك'),
      shownTitle ?? noun ?? 'مهمة',
    ].join(' '),
    'UNASSIGNED' => withTitle(verb('ترك', 'تركت')),
    'REOPENED' => withTitle(verb('أعاد فتح', 'أعادت فتح', 'أعدت فتح')),
    'STATUS_CHANGED' => withTitle(verb('غيّر حالة', 'غيّرت حالة')),
    'PAYMENT_RECORDED' => withTitle(verb('سجّل', 'سجّلت')),
    'PAYMENT_REVERSED' => withTitle(verb('عكس', 'عكست')),
    'INVITED' => withTitle(verb('دعا', 'دعت', 'دعوت')),
    'MEMBER_LEFT' => verb('خرج من الخطة', 'خرجت من الخطة'),
    // RA-MO-272: the owner took a right away. The entry stands under the
    // participant, who did nothing, and it read as a bare «أنت سجّلت». The
    // line says what changed, in words that fit a man or a woman.
    'SECTION_REVOKED' => switch (event.section) {
      'TASKS' => 'بلا صلاحية المهام من الآن',
      'GUESTS' => 'بلا صلاحية الضيوف من الآن',
      'PROVIDERS' => 'بلا صلاحية المزوّدين من الآن',
      'MONEY' => 'بلا صلاحية المال من الآن',
      _ => 'تغيّرت الصلاحيات',
    },
    _ => withTitle(verb('سجّل', 'سجّلت')),
  };
}

String _asIs(String text) => text;
