part of 'participant_tasks_screen.dart';

/// «كل مهام الخطة» (D52): d01's sections without a single control, each
/// task with when it is due and the letter of whoever does it. Nothing here
/// opens or changes a task.
class _PlanTasks extends StatelessWidget {
  const _PlanTasks({
    required this.weddingPlanId,
    required this.provider,
    required this.ownerWord,
    required this.readOnlyNote,
    required this.onRetry,
    this.memoryNote,
  });

  final String weddingPlanId;
  final PlanReadViewProvider? provider;
  final String ownerWord;

  /// D112 (Q-21): the owner reading the plan in the memories.
  final String? memoryNote;

  /// «يشوف بس»: say once that the tasks are followed, not edited.
  final bool readOnlyNote;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final view = provider?.viewOf(weddingPlanId);
    if (view == null) {
      final failed =
          provider?.errorMessage != null && provider?.isLoading != true;
      return Padding(
        padding: const EdgeInsets.only(top: AarastV3Space.x3),
        child: JourneyListState(
          phase: failed ? JourneyListPhase.error : JourneyListPhase.loading,
          section: JourneySection.tasks,
          onRetry: failed ? onRetry : null,
        ),
      );
    }
    final today = appNow();
    final byTask = {for (final task in view.tasks) task.id: task};
    final groups = groupTasks([
      for (final task in view.tasks) task.toTask(),
    ], today);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (readOnlyNote) ...[
          const SizedBox(height: AarastV3Space.x3),
          JourneyNote(
            key: const ValueKey('participant-tasks-read-only'),
            text:
                memoryNote ??
                context.say(
                  'تتابع إلى أين وصلت المهام. الإضافة والتعديل عند $ownerWord.',
                  'تتابعين إلى أين وصلت المهام. الإضافة والتعديل عند $ownerWord.',
                ),
            icon: LucideIcons.eye,
            color: AarastV3Color.textMuted,
            soft: AarastV3Color.paper,
          ),
        ],
        // RA-MO-258 (D87): a refused refresh, or the phone's copy.
        if (provider?.errorMessage != null || provider?.isStale == true) ...[
          const SizedBox(height: AarastV3Space.x3),
          JourneyListNotice(
            offline: provider?.errorMessage == null,
            onRetry: onRetry,
          ),
        ],
        if (view.tasks.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: AarastV3Space.x3),
            child: JourneyListState(
              key: ValueKey('participant-plan-tasks-empty'),
              phase: JourneyListPhase.empty,
              section: JourneySection.tasks,
              emptyIcon: LucideIcons.listChecks,
              emptyTitle: 'لا مهام في الخطة بعد',
            ),
          ),
        for (final entry in groups.entries) ...[
          TaskGroupTitle(group: entry.key, count: entry.value.length),
          JourneyBox(
            padding: const EdgeInsets.symmetric(vertical: AarastV3Space.x1),
            child: Column(
              children: [
                for (final (index, task) in entry.value.indexed) ...[
                  if (index > 0) const _RowDivider(),
                  _PlanRow(
                    key: ValueKey('participant-plan-task-${task.id}'),
                    task: task,
                    read: byTask[task.id]!,
                    ownerWord: ownerWord,
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// One of the plan's tasks, read only: its circle, title, when, and who.
class _PlanRow extends StatelessWidget {
  const _PlanRow({
    required this.task,
    required this.read,
    required this.ownerWord,
    super.key,
  });

  final WeddingTask task;
  final PlanReadTask read;
  final String ownerWord;

  @override
  Widget build(BuildContext context) {
    final who = read.whoLine(ownerWord: ownerWord);
    final meta = taskWhenLabel(task);
    final letter = read.letter(ownerWord: ownerWord);
    return Semantics(
      label: [task.title, meta, ?who].join('، '),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.all(AarastV3Space.x3),
        child: Row(
          children: [
            _TaskCircle(done: task.isDone),
            const SizedBox(width: AarastV3Space.x1),
            Expanded(
              child: _TaskText(task: task, meta: meta, late: isTaskLate(task)),
            ),
            if (letter != null) ...[
              const SizedBox(width: AarastV3Space.x2),
              JourneyAvatar(
                letter: letter,
                color: read.assignee == PlanReadAssignee.you
                    ? context.accent.primary
                    : AarastV3Color.primary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
