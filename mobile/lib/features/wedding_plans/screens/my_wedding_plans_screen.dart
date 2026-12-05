import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/arabic_count.dart';
import '../../../core/utils/plan_day.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../../account_contexts/account_contexts_api.dart'
    show AccountContext, AccountContextController, AccountContextRole;
import '../models/wedding_plan.dart';
import '../providers/wedding_plans_provider.dart';

/// w11 «خططك» as a page, for the routes that land on the plans list (no
/// open plan, after an archive). «حسابي» opens the same list as a sheet
/// with [showPlanSwitcherSheet].
class MyWeddingPlansScreen extends StatelessWidget {
  const MyWeddingPlansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AarastScreenFrame(
      backgroundColor: AarastV3Color.canvas,
      child: ListView(
        padding: AarastV3Density.pageInsets,
        children: [
          JourneySubHeader(
            title: 'خططك',
            onBack: () =>
                context.canPop() ? context.pop() : context.go(AppRouter.home),
          ),
          const _PlanSwitcher(),
        ],
      ),
    );
  }
}

/// w11 over «حسابي»: every plan of yours and every plan you help in, the
/// open one marked, archived ones listed but closed (`set-active` refuses
/// them), and «خطة جديدة» (D28).
Future<void> showPlanSwitcherSheet(BuildContext context) {
  return showJourneySheet<void>(
    context: context,
    builder: (_) => JourneySheetBody(
      title: 'خططك',
      children: [const _PlanSwitcher(inSheet: true)],
    ),
  );
}

/// One row of w11: an owned plan or a plan you help in.
class _PlanEntry {
  const _PlanEntry.owned(WeddingPlan this.plan) : helped = null;

  const _PlanEntry.helped(AccountContext this.helped) : plan = null;

  final WeddingPlan? plan;

  /// The path of a plan you help in: its name and the membership's one name
  /// ([AccountContext.memberName], NEW-963).
  final AccountContext? helped;

  String? get contextKey => helped?.contextKey;

  String get name => plan?.title ?? helped?.displayName ?? '';
  bool get archived => plan?.status == 'ARCHIVED';
}

class _PlanSwitcher extends StatefulWidget {
  const _PlanSwitcher({this.inSheet = false});

  final bool inSheet;

  @override
  State<_PlanSwitcher> createState() => _PlanSwitcherState();
}

class _PlanSwitcherState extends State<_PlanSwitcher> {
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<WeddingPlansProvider>().loadMyWeddingPlans();
    });
  }

  @override
  Widget build(BuildContext context) {
    final plans = context.watch<WeddingPlansProvider>();
    final accounts = context.watch<AccountContextController?>();
    final selected = accounts?.selectedContext;
    final openPlanId = selected?.isPlan == true
        ? selected?.weddingPlanId
        : null;
    final entries = <_PlanEntry>[
      for (final plan in plans.plans.where((plan) => !_isArchived(plan)))
        _PlanEntry.owned(plan),
      for (final helped in accounts?.contexts ?? const [])
        if (helped.isPlan &&
            helped.isAvailable &&
            helped.role == AccountContextRole.contributor)
          _PlanEntry.helped(helped),
      for (final plan in plans.plans.where(_isArchived)) _PlanEntry.owned(plan),
    ];

    if (plans.isLoading && plans.plans.isEmpty) {
      return const JourneyListState(
        phase: JourneyListPhase.loading,
        section: JourneySection.home,
      );
    }
    if (plans.errorMessage != null && plans.plans.isEmpty) {
      return JourneyListState(
        phase: JourneyListPhase.error,
        section: JourneySection.home,
        onRetry: plans.loadMyWeddingPlans,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (plans.isStale) ...[
          // D87: an old copy of the plans; opening one reads it afresh.
          JourneyListNotice(offline: true, onRetry: plans.loadMyWeddingPlans),
          const SizedBox(height: AarastV3Space.x2),
        ],
        for (final entry in entries) ...[
          _PlanCard(
            key: ValueKey(
              'plan-switcher-${entry.plan?.id ?? entry.contextKey}',
            ),
            entry: entry,
            open: entry.plan != null
                ? entry.plan!.id == openPlanId
                : entry.contextKey == selected?.contextKey,
            // D112 (Q-21): a plan in the memories opens too, to be read.
            onTap: _opening ? null : () => _open(entry),
          ),
          const SizedBox(height: AarastV3Space.x2),
        ],
        AarastPressable(
          key: const ValueKey('plan-switcher-new'),
          onTap: () {
            if (widget.inSheet) Navigator.of(context).pop();
            GoRouter.of(context).push(AppRouter.createWeddingPlan);
          },
          borderRadius: BorderRadius.circular(AarastV3Radius.card),
          semanticLabel: 'خطة جديدة',
          child: JourneyBox(
            color: context.accent.primarySoft,
            padding: const EdgeInsets.symmetric(vertical: AarastV3Space.x3),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(LucideIcons.plus, color: context.accent.primary),
                const SizedBox(width: AarastV3Space.x2),
                Text(
                  'خطة جديدة',
                  style: JourneyType.of(
                    JourneyType.lead,
                    weight: JourneyType.bold,
                    color: context.accent.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AarastV3Space.x2),
        // Critique خ1: a note on the button's own fill read as a second
        // button; it is plain words under it.
        JourneyNote(
          tone: JourneyNoteTone.bare,
          text: context.say(
            'يمكنك فتح أكثر من خطة، لعرس أخيك مثلًا. ولكل خطة مشاركوها '
                'ومالها.',
            'يمكنكِ فتح أكثر من خطة، لعرس أخيكِ مثلًا. ولكل خطة '
                'مشاركوها ومالها.',
          ),
        ),
      ],
    );
  }

  static bool _isArchived(WeddingPlan plan) => plan.status == 'ARCHIVED';

  Future<void> _open(_PlanEntry entry) async {
    final accounts = context.read<AccountContextController>();
    final router = GoRouter.of(context);
    final plan = entry.plan;
    final current = accounts.selectedContext;
    if (plan != null && current?.weddingPlanId == plan.id) {
      if (widget.inSheet) Navigator.of(context).pop();
      router.go(AppRouter.weddingPlanDashboard(plan.id));
      return;
    }
    final helpedPlanId = current?.weddingPlanId;
    if (plan == null &&
        current?.contextKey == entry.contextKey &&
        helpedPlanId != null) {
      if (widget.inSheet) Navigator.of(context).pop();
      // A plan helped in opens on the participant's tabs (x06).
      router.go(AppRouter.home);
      return;
    }
    if (plan != null && entry.archived) {
      await _openMemory(accounts, router, plan);
      return;
    }
    setState(() => _opening = true);
    var key = entry.contextKey;
    if (plan != null) {
      await accounts.refresh();
      if (!mounted) return;
      for (final candidate in accounts.contexts) {
        if (candidate.isPlan &&
            candidate.isAvailable &&
            candidate.role == AccountContextRole.owner &&
            candidate.weddingPlanId == plan.id) {
          key = candidate.contextKey;
          break;
        }
      }
    }
    final opened = key != null && await accounts.select(key);
    if (!mounted) return;
    setState(() => _opening = false);
    if (!opened) {
      AarastToast.showError(
        context,
        accounts.errorMessage ??
            'لم نتمكن من فتح الخطة. ${context.say('أعد', 'أعيدي')} المحاولة.',
      );
      return;
    }
    final planId = accounts.selectedContext?.weddingPlanId;
    if (widget.inSheet) Navigator.of(context).pop();
    if (planId == null) return;
    router.go(
      plan != null ? AppRouter.weddingPlanDashboard(planId) : AppRouter.home,
    );
  }

  /// D112 (Q-21), the owner's word: the owner of an archived plan reads it.
  /// It opens as the server lists it, a read-only path with no write right,
  /// through the reading pages; it is never made the active plan.
  Future<void> _openMemory(
    AccountContextController accounts,
    GoRouter router,
    WeddingPlan plan,
  ) async {
    String? memoryKey() => accounts.contexts
        .where((path) => path.isOwnerMemory && path.weddingPlanId == plan.id)
        .firstOrNull
        ?.contextKey;

    setState(() => _opening = true);
    // The paths on the phone may be from before the plan was archived.
    if (memoryKey() == null) await accounts.refresh();
    final key = memoryKey();
    final opened = key != null && await accounts.openReadOnlyContext(key);
    if (!mounted) return;
    setState(() => _opening = false);
    if (!opened) {
      AarastToast.showError(
        context,
        'لم نتمكن من فتح الخطة. ${context.say('أعد', 'أعيدي')} المحاولة.',
      );
      return;
    }
    if (widget.inSheet) Navigator.of(context).pop();
    router.go(AppRouter.home);
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.entry,
    required this.open,
    required this.onTap,
    super.key,
  });

  final _PlanEntry entry;
  final bool open;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final plan = entry.plan;
    final archived = entry.archived;
    final helped = plan == null;
    final color = archived
        ? AarastV3Color.textFaint
        : helped
        ? AarastV3Color.brandAccentStrong
        : context.accent.primary;
    // RA-MO-159: one name for the state («في الذكريات», in the line under
    // the name); the tag says what opening it gives.
    final (String? tag, Color tagColor, Color tagSoft) = archived
        ? (
            open ? 'مفتوحة' : 'للقراءة',
            AarastV3Color.textMuted,
            AarastV3Color.line,
          )
        : helped
        ? (
            entry.helped!.memberName(feminine: context.journeyProfile.feminine),
            AarastV3Color.amber,
            AarastV3Color.amberSoft,
          )
        : open
        ? ('مفتوحة', context.accent.primary, context.accent.primarySoft)
        : (null, context.accent.primary, context.accent.primarySoft);
    final name = entry.name.trim();
    final card = Container(
      padding: const EdgeInsets.all(AarastV3Space.x3),
      decoration: BoxDecoration(
        color: AarastV3Color.paper,
        borderRadius: BorderRadius.circular(AarastV3Radius.card),
        border: Border.all(
          color: open ? context.accent.primary : AarastV3Color.line,
          width: open ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          JourneyAvatar(
            letter: name.isEmpty ? '' : _firstLetter(name),
            color: color,
            size: AarastV3Size.mark,
          ),
          const SizedBox(width: AarastV3Space.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: JourneyType.of(
                    JourneyType.lead,
                    weight: JourneyType.bold,
                  ),
                ),
                Text(
                  _subtitle(entry, context.journeyProfile),
                  style: JourneyType.of(
                    JourneyType.small,
                    color: AarastV3Color.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (tag != null)
            JourneyTag(label: tag, color: tagColor, soft: tagSoft),
        ],
      ),
    );
    if (onTap == null) {
      return Semantics(
        label: '$name، ${_subtitle(entry, context.journeyProfile)}',
        child: card,
      );
    }
    return AarastPressable(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AarastV3Radius.card),
      semanticLabel: '$name، ${_subtitle(entry, context.journeyProfile)}',
      child: card,
    );
  }

  /// «عرس محمد» opens on «م», skipping the word «عرس».
  static String _firstLetter(String name) {
    final words = name.split(RegExp(r'\s+'));
    final word = words.length > 1 && words.first == 'عرس' ? words[1] : name;
    return word.characters.first;
  }

  /// «خطتك · 96 يوم», «أنت مشارك», «في الذكريات · 2025», said to the
  /// reader as who they are (B5): «أنتِ مشاركة» for سلمى. A plan helped in
  /// says the membership's one name (NEW-963).
  static String _subtitle(_PlanEntry entry, JourneyProfile reader) {
    final plan = entry.plan;
    if (plan == null) {
      return entry.helped!.memberYou(feminine: reader.feminine);
    }
    final day = plan.weddingDate;
    if (entry.archived) {
      return 'في الذكريات · ${(day ?? plan.updatedAt).year}';
    }
    if (day == null) return 'خطتك';
    // D11: from today in Sana'a, as the server counts (RA-MO-20).
    final left = daysUntilPlanDay(day);
    if (left < 0) return 'خطتك · مرّ العرس';
    if (left == 0) return 'خطتك · اليوم';
    // The count stands as a subject here, so two days are «يومان».
    return 'خطتك · ${left == 2 ? 'يومان' : arabicDays(left)}';
  }
}
