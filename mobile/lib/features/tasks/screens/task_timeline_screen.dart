import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/plan_day.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/utils/arabic_for.dart';
import '../../../core/utils/name_letter.dart';
import '../../../core/widgets/aarast_share_sheet.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../../account_contexts/account_contexts_api.dart'
    show AccountContextController;
import '../../auth/auth_api.dart' show AuthActionGuard, AuthController;
import '../../catalogs/catalogs_api.dart' show ReferenceCatalogProvider;
import '../../sharing/sharing_api.dart' show SharedMember, SharingProvider;
import '../../wedding_plans/wedding_plans_api.dart'
    show DashboardSummaryProvider, WeddingPlansProvider, publishTaskPlanPulse;
import '../models/task_share_text.dart';
import '../models/task_starter_catalog.dart';
import '../models/wedding_task.dart';
import '../providers/task_timeline_provider.dart';
import '../utils/task_display.dart';
import '../utils/task_groups.dart';
import '../utils/task_people.dart';
import '../utils/task_plan_title.dart';
import '../widgets/task_group_title.dart';
import '../widgets/task_progress_hero.dart';
import '../widgets/task_postpone.dart';
import '../widgets/task_row.dart';
import '../widgets/task_starter_sheet.dart';

part 'task_timeline_screen.hero.dart';
part 'task_timeline_screen.logic.dart';
part 'task_timeline_screen.months.dart';
part 'task_timeline_screen.starter.dart';

/// d01 «المهام»: what is late, this week, this month and later, filtered by
/// whose task it is, with the done count. Swipe or tap the circle to finish
/// a task; tap it for its details.
class TaskTimelineScreen extends StatefulWidget {
  const TaskTimelineScreen({
    required this.weddingPlanId,
    this.showHeaderAdd = true,
    super.key,
  });

  final String weddingPlanId;

  /// Whether the header draws its own «+». False where a shell already
  /// floats one over this tab: the two went to the same form, and with the
  /// empty list's «أضف مهمة» that made three controls for one action on one
  /// screen. It stays true on /wedding-plans/:id/timeline, which carries no
  /// shell and so no floating button.
  final bool showHeaderAdd;

  @override
  State<TaskTimelineScreen> createState() => _TaskTimelineScreenState();
}

class _TaskTimelineScreenState extends State<TaskTimelineScreen> {
  String _person = _everyone;
  bool _showDone = false;

  /// The cancelled tasks, collapsed like the finished ones. They need a way
  /// in: the list is the only door to a task's details.
  bool _showCancelled = false;

  /// w24: the list (false) or the months timeline (true).
  bool _byMonth = false;
  bool _didRequestMembers = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void didUpdateWidget(covariant TaskTimelineScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.weddingPlanId != widget.weddingPlanId) {
      _didRequestMembers = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _start());
    }
  }

  void _start() {
    if (!mounted) return;
    context.read<TaskTimelineProvider>().load(widget.weddingPlanId);
    if (_didRequestMembers ||
        AuthActionGuard.isLocalGuestPlanId(widget.weddingPlanId)) {
      return;
    }
    final sharing = context.read<SharingProvider?>();
    if (sharing == null) return;
    _didRequestMembers = true;
    sharing.loadMembers(widget.weddingPlanId);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskTimelineProvider>();
    final members = planMembers(
      context.watch<SharingProvider?>()?.members ?? const <SharedMember>[],
      widget.weddingPlanId,
    );
    final sharing = context.watch<SharingProvider?>();
    final user = context.watch<AuthController?>()?.user;
    final userId = user?.id;
    final selfName = user?.name.trim() ?? '';
    final selfLetter = nameLetter(selfName, empty: 'أ');
    final today = appNow();
    final tasks = provider.tasks
        .where((task) => task.weddingPlanId == widget.weddingPlanId)
        .map((task) => withMemberNamed(task, members))
        .toList();
    // The members were asked for and did not arrive, while a task here is
    // given to one of them and so reads «عضو مشارك» (RA-MO-15: the note
    // showed over any task, saying names were missing that nobody needed).
    final membersUnread =
        !AuthActionGuard.isLocalGuestPlanId(widget.weddingPlanId) &&
        _didRequestMembers &&
        members.isEmpty &&
        sharing?.errorMessage != null &&
        tasks.any(
          (task) =>
              task.hasResponsibleParticipant &&
              !task.isMineFor(userId) &&
              task.responsibleLabel == 'عضو مشارك',
        );
    final people = _people(tasks, userId);
    final person =
        _person == _everyone || _person == _mine || people.contains(_person)
        ? _person
        : _everyone;
    final visible = person == _everyone
        ? tasks
        : tasks.where((task) => _personKey(task, userId) == person).toList();

    // RA-MO-367: the list's rows are slivers, built as they come into view.
    final List<Widget> body;
    if (provider.isLoading && tasks.isEmpty) {
      body = const [
        SliverToBoxAdapter(
          child: JourneyListState(
            phase: JourneyListPhase.loading,
            section: JourneySection.tasks,
          ),
        ),
      ];
    } else if (provider.loadErrorMessage != null && tasks.isEmpty) {
      body = [
        SliverToBoxAdapter(
          child: JourneyListState(
            phase: JourneyListPhase.error,
            section: JourneySection.tasks,
            errorTitle: context.text.sectionLoadFailed(
              JourneySection.tasks.labelOf(context),
            ),
            errorMessage: provider.loadErrorMessage,
            onRetry: () => provider.load(widget.weddingPlanId),
          ),
        ),
      ];
    } else if (tasks.isEmpty) {
      body = [
        SliverToBoxAdapter(
          child: JourneyListState(
            phase: JourneyListPhase.empty,
            section: JourneySection.tasks,
            emptyIcon: LucideIcons.listChecks,
            emptyTitle: 'لا مهام بعد',
            // No add button of its own: the header's «+» (or the shell's
            // floating one) is the one add, and «ابدأ بمهام جاهزة» above is
            // the other way in. Two buttons did the same (UX critique t01).
          ),
        ),
      ];
    } else {
      final groups = groupTasks(visible, today);
      body = _byMonth
          ? [
              SliverToBoxAdapter(
                child: _MonthsTimeline(
                  tasks: visible,
                  onOpen: (task) => context.push(
                    AppRouter.taskDetails(widget.weddingPlanId, task.id),
                    extra: task,
                  ),
                ),
              ),
            ]
          : [
              for (final entry in groups.entries)
                if (isOpenTaskGroup(entry.key)) ...[
                  SliverToBoxAdapter(
                    child: TaskGroupTitle(
                      group: entry.key,
                      count: entry.value.length,
                    ),
                  ),
                  _taskBox(provider, entry.value, person, selfLetter),
                ],
              if (groups[TaskGroup.done] case final finished?) ...[
                const SliverToBoxAdapter(
                  child: SizedBox(height: AarastV3Space.x1),
                ),
                SliverToBoxAdapter(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: JourneyTextAction(
                      key: const ValueKey('tasks-toggle-done'),
                      label: _showDone
                          ? 'إخفاء المنجزة'
                          : 'المنجزة · ${finished.length}',
                      icon: _showDone
                          ? LucideIcons.chevronUp
                          : LucideIcons.chevronDown,
                      color: context.accent.primary,
                      onPressed: () => setState(() => _showDone = !_showDone),
                    ),
                  ),
                ),
                if (_showDone) _taskBox(provider, finished, person, selfLetter),
              ],
              if (groups[TaskGroup.cancelled] case final cancelled?) ...[
                const SliverToBoxAdapter(
                  child: SizedBox(height: AarastV3Space.x1),
                ),
                SliverToBoxAdapter(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: JourneyTextAction(
                      key: const ValueKey('tasks-toggle-cancelled'),
                      label: _showCancelled
                          ? 'إخفاء الملغية'
                          : 'الملغية · ${cancelled.length}',
                      icon: _showCancelled
                          ? LucideIcons.chevronUp
                          : LucideIcons.chevronDown,
                      color: AarastV3Color.textMuted,
                      onPressed: () =>
                          setState(() => _showCancelled = !_showCancelled),
                    ),
                  ),
                ),
                if (_showCancelled)
                  _taskBox(provider, cancelled, person, selfLetter),
              ],
              // Critique مه2: no standing line teaching the swipe; the
              // task's circle is the way to finish it, the swipe a shortcut.
            ];
    }

    return AarastScreenFrame(
      backgroundColor: AarastV3Color.canvas,
      child: RefreshIndicator(
        color: context.accent.primary,
        onRefresh: () => provider.load(widget.weddingPlanId),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AarastV3Space.x4,
                AarastV3Space.x3,
                AarastV3Space.x4,
                AarastV3Density.pageBottomWithQuickAction,
              ),
              sliver: SliverMainAxisGroup(
                slivers: [
                  SliverList.list(
                    children: [
                      JourneyTabHeader(
                        title: 'المهام',
                        status: _statusLine(
                          visible,
                          today,
                          context.journeyProfile,
                          filtered: person != _everyone,
                        ),
                        actions: [
                          if (tasks.isNotEmpty)
                            JourneyRoundButton(
                              key: const Key('tasks-share-summary'),
                              icon: LucideIcons.share2,
                              tooltip: context.say(
                                'شارك المهام على واتساب',
                                'شاركي المهام على واتساب',
                              ),
                              // What the screen shows, so «خلصنا X من Y» matches it.
                              onPressed: () => _share(visible, person),
                            ),
                          if (widget.showHeaderAdd)
                            JourneyRoundButton(
                              key: const Key('tasks-add'),
                              icon: LucideIcons.plus,
                              tooltip: 'مهمة جديدة',
                              onPressed: _add,
                            ),
                        ],
                      ),
                      const SizedBox(height: AarastV3Space.x3),
                      // A task assigned to a participant shows «عضو مشارك» until the
                      // plan's members are read; a failed read leaves every one of
                      // them under that one placeholder, and a filter chip by that
                      // name, with nothing saying a name is missing rather than
                      // absent.
                      if (membersUnread) ...[
                        JourneyNote(
                          key: const ValueKey('tasks-members-unread'),
                          icon: LucideIcons.userX,
                          color: AarastV3Color.textMuted,
                          soft: AarastV3Color.paper,
                          text:
                              'لم نتمكن من تحميل أسماء المشاركين، فمن عليهم مهام يظهرون '
                              '«عضو مشارك». المهام ومواعيدها صحيحة.',
                        ),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: JourneyTextAction(
                            key: const ValueKey('tasks-members-retry'),
                            label: context.say(
                              'أعد المحاولة',
                              'أعيدي المحاولة',
                            ),
                            icon: LucideIcons.refreshCw,
                            color: context.accent.primary,
                            onPressed: () => context
                                .read<SharingProvider?>()
                                ?.loadMembers(widget.weddingPlanId),
                          ),
                        ),
                        const SizedBox(height: AarastV3Space.x3),
                      ],
                      if ((provider.loadErrorMessage != null ||
                              provider.isStale) &&
                          tasks.isNotEmpty) ...[
                        JourneyListNotice(
                          offline: provider.loadErrorMessage == null,
                          keepsChanges: true,
                          onRetry: () => provider.load(widget.weddingPlanId),
                        ),
                        const SizedBox(height: AarastV3Space.x3),
                      ],
                      if (tasks.isNotEmpty) ...[
                        _TasksHero(tasks: visible, today: today),
                        const SizedBox(height: AarastV3Space.x3),
                        JourneyTabSwitch(
                          key: const ValueKey('tasks-view'),
                          labels: const ['القائمة', 'الوقت'],
                          selected: _byMonth ? 1 : 0,
                          color: context.accent.primary,
                          onSelected: (index) =>
                              setState(() => _byMonth = index == 1),
                        ),
                        const SizedBox(height: AarastV3Space.x3),
                        _PeopleFilter(
                          people: people,
                          selected: person,
                          onSelected: (value) =>
                              setState(() => _person = value),
                        ),
                        const SizedBox(height: AarastV3Space.x1),
                      ],
                      // RA-MO-184: only once the plan's tasks are known. While they
                      // were still being read, or the read had failed with nothing
                      // to show, the card offered the ready-made tasks against an
                      // empty list: none was marked «في خطتك» and adding them made a
                      // second copy of each (the server adds what it is sent).
                      if (tasks.length < _starterTaskThreshold &&
                          !provider.isLoading &&
                          !(tasks.isEmpty &&
                              provider.loadErrorMessage != null)) ...[
                        const SizedBox(height: AarastV3Space.x2),
                        _StarterTasksCard(
                          onOpen: () => _openTaskStarterSheet(
                            context,
                            provider,
                            widget.weddingPlanId,
                          ),
                        ),
                        const SizedBox(height: AarastV3Space.x2),
                      ],
                    ],
                  ),
                  ...body,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _taskBox(
    TaskTimelineProvider provider,
    List<WeddingTask> tasks,
    String person,
    String selfLetter,
  ) {
    // RA-MO-367: the box is the JourneyBox's surface around a lazy list.
    return DecoratedSliver(
      decoration: JourneyBox.decorationOf(),
      sliver: SliverList.separated(
        itemCount: tasks.length,
        separatorBuilder: (context, index) => const Divider(
          height: AarastV3Space.hair,
          indent: 16,
          endIndent: 16,
          color: AarastV3Color.line,
        ),
        itemBuilder: (context, index) =>
            _swipeable(provider, tasks[index], person, selfLetter),
      ),
    );
  }

  /// Open tasks finish with a swipe; the row stays until the provider moves
  /// it to «خلصت».
  Widget _swipeable(
    TaskTimelineProvider provider,
    WeddingTask task,
    String person,
    String selfLetter,
  ) {
    final open = task.isOpen;
    final row = TaskRow(
      key: ValueKey('task-row-${task.id}'),
      task: task,
      busy: provider.isSubmitting,
      selfLetter: selfLetter,
      selfUserId: context.read<AuthController?>()?.user?.id,
      showResponsible: person == _everyone,
      onToggle: task.status == 'CANCELLED'
          ? null
          : () => open ? _finish(provider, task) : _reopen(provider, task),
      onOpen: () => context.push(
        AppRouter.taskDetails(widget.weddingPlanId, task.id),
        extra: task,
      ),
      onPostpone: open && isTaskLate(task)
          ? () => _postpone(provider, task)
          : null,
    );
    if (!open) return row;
    return Dismissible(
      key: ValueKey('task-swipe-${task.id}'),
      direction: DismissDirection.startToEnd,
      confirmDismiss: (_) async {
        // The circle waits while a save runs; the swipe waits with it.
        if (provider.isSubmitting) return false;
        unawaited(_finish(provider, task));
        return false;
      },
      background: Container(
        color: AarastV3Color.mint,
        alignment: AlignmentDirectional.centerStart,
        padding: const EdgeInsetsDirectional.only(start: AarastV3Space.x5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.check, color: AarastV3Color.onPrimary),
            const SizedBox(width: AarastV3Space.x2),
            Text(
              'أنجزتها',
              style: JourneyType.of(
                JourneyType.lead,
                weight: JourneyType.bold,
                color: AarastV3Color.onPrimary,
              ),
            ),
          ],
        ),
      ),
      child: row,
    );
  }

  /// w26: a late task moves to a new day from the list itself.
  Future<void> _postpone(
    TaskTimelineProvider provider,
    WeddingTask task,
  ) async {
    final date = await showTaskPostponeSheet(context, task);
    if (date == null || !mounted) return;
    final ok = await provider.rescheduleTask(widget.weddingPlanId, task, date);
    if (!mounted) return;
    if (ok) {
      publishTaskPlanPulse(
        context,
        weddingPlanId: widget.weddingPlanId,
        summary: provider.summary,
      );
    } else {
      AarastToast.showError(
        context,
        provider.errorMessage ?? 'لم نتمكن من تغيير الموعد',
      );
    }
  }

  void _add() => context.push(AppRouter.createTask(widget.weddingPlanId));

  void _share(List<WeddingTask> tasks, String person) {
    final name = taskPlanTitle(context, widget.weddingPlanId);
    showAarastShareSheet(
      context: context,
      title: 'مشاركة تقدّم المهام',
      buildText: (_) => taskShareText(
        tasks,
        planTitle: name ?? 'خطتنا',
        // RA-MO-204: «متأخرة» counted from today in Sana'a, as the list.
        today: sanaaToday(),
        scope: switch (person) {
          _everyone => null,
          _mine => 'ما عليّ',
          _ => 'ما على $person',
        },
      ),
    );
  }

  Future<void> _finish(TaskTimelineProvider provider, WeddingTask task) async {
    final previous = task.status;
    final ok = await provider.markTaskDone(widget.weddingPlanId, task);
    if (!mounted) return;
    if (!ok) {
      AarastToast.showError(
        context,
        provider.errorMessage ?? 'لم نتمكن من إنجاز المهمة',
      );
      return;
    }
    publishTaskPlanPulse(
      context,
      weddingPlanId: widget.weddingPlanId,
      summary: provider.summary,
    );
    AarastToast.showSuccess(
      context,
      'أُنجزت ${task.title}',
      action: SnackBarAction(
        label: 'تراجع',
        textColor: AarastV3Color.onPrimary,
        // A failed undo used to say nothing and leave the task closed.
        onPressed: () => unawaited(_undoFinish(provider, task, previous)),
      ),
    );
  }

  /// Puts the task back the way it was. The toast's «تراجع» is the only
  /// way out of a mistaken close, so its own failure has to be said.
  Future<void> _undoFinish(
    TaskTimelineProvider provider,
    WeddingTask task,
    String previous,
  ) async {
    final ok = await provider.updateTaskStatus(
      widget.weddingPlanId,
      task,
      previous,
    );
    if (!mounted) return;
    if (ok) {
      publishTaskPlanPulse(
        context,
        weddingPlanId: widget.weddingPlanId,
        summary: provider.summary,
      );
      return;
    }
    AarastToast.showError(
      context,
      provider.errorMessage ?? 'لم نتمكن من إعادة فتح المهمة. ما زالت منجزة.',
    );
  }

  Future<void> _reopen(TaskTimelineProvider provider, WeddingTask task) async {
    final ok = await provider.reopenTask(widget.weddingPlanId, task);
    if (!mounted) return;
    if (ok) {
      publishTaskPlanPulse(
        context,
        weddingPlanId: widget.weddingPlanId,
        summary: provider.summary,
      );
    } else {
      AarastToast.showError(
        context,
        provider.errorMessage ?? 'لم نتمكن من فتح المهمة',
      );
    }
  }
}

/// «الكل», «لي» and each other responsible person.
class _PeopleFilter extends StatelessWidget {
  const _PeopleFilter({
    required this.people,
    required this.selected,
    required this.onSelected,
  });

  final List<String> people;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (key, label) in [
                  (_everyone, 'الكل'),
                  (_mine, 'لي'),
                  for (final name in people) (name, arabicFor(name)),
                ]) ...[
                  JourneyChip(
                    key: ValueKey('task-person-${key.isEmpty ? 'all' : key}'),
                    label: label,
                    selected: selected == key,
                    selectedColor: context.accent.primary,
                    onTap: () => onSelected(key),
                  ),
                  const SizedBox(width: AarastV3Space.x2),
                ],
              ],
            ),
          ),
        ),
        // Critique مه1: «1 من 5» beside the chips said, without a name, what
        // the title and «اللي خلصت» already say.
      ],
    );
  }
}
