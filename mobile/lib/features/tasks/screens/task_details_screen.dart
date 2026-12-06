import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/phone/phone_links.dart';
import '../../../core/phone/phone_message_links.dart';
import '../../../core/phone/phone_number_utils.dart';
import '../../../core/push/push_permission_moment.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/routing/pop_or_go.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/plan_day.dart';
import '../../../core/utils/arabic_for.dart';
import '../../../core/utils/arabic_count.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/utils/name_letter.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../../account_contexts/account_contexts_api.dart'
    show AccountContext, AccountContextController, AccountContextRole;
import '../../auth/auth_api.dart' show AuthActionGuard, AuthController;
import '../../finance/finance_api.dart' show FinanceProvider;
import '../../sharing/sharing_api.dart' show SharedMember, SharingProvider;
import '../../wedding_plans/wedding_plans_api.dart' show publishTaskPlanPulse;
import '../models/task_message_text.dart';
import '../models/wedding_task.dart';
import '../providers/task_timeline_provider.dart';
import '../utils/task_display.dart';
import '../utils/task_people.dart';
import '../utils/task_plan_title.dart';
import '../widgets/task_checklist_section.dart';
import '../widgets/task_link_sheet.dart';
import '../widgets/task_message_offer.dart';
import '../widgets/task_postpone.dart';

part 'task_details_screen.reminder.dart';
part 'task_details_screen.sheets.dart';

/// d04 «تفاصيل مهمة» (and d05, a task made of steps): when, who, the steps,
/// how to reach the responsible person, and «خلصت» / «أجّلها». The menu
/// (x16) hands it over, moves its date, reopens, cancels or deletes it.
class TaskDetailsScreen extends StatefulWidget {
  const TaskDetailsScreen({
    required this.weddingPlanId,
    required this.taskId,
    this.initialTask,
    super.key,
  });

  final String weddingPlanId;
  final String taskId;
  final WeddingTask? initialTask;

  @override
  State<TaskDetailsScreen> createState() => _TaskDetailsScreenState();
}

class _TaskDetailsScreenState extends State<TaskDetailsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<TaskTimelineProvider>();
      final known = provider.tasks.any((task) => task.id == widget.taskId);
      if (!known) provider.load(widget.weddingPlanId);
      _loadMembersIfMissing();
    });
  }

  /// Opened straight from a notice, the plan's members were never read: a
  /// task given to one of them names them, and the page calls them.
  void _loadMembersIfMissing() {
    if (AuthActionGuard.isLocalGuestPlanId(widget.weddingPlanId)) return;
    final sharing = context.read<SharingProvider?>();
    if (sharing == null) return;
    if (planMembers(sharing.members, widget.weddingPlanId).isNotEmpty) return;
    sharing.loadMembers(widget.weddingPlanId);
  }

  WeddingTask? _task(TaskTimelineProvider provider) {
    final members = planMembers(
      context.watch<SharingProvider?>()?.members ?? const <SharedMember>[],
      widget.weddingPlanId,
    );
    for (final task in provider.tasks) {
      if (task.id == widget.taskId) return withMemberNamed(task, members);
    }
    final initial = widget.initialTask;
    return provider.tasks.isEmpty && initial != null
        ? withMemberNamed(initial, members)
        : null;
  }

  void _back() => context.popOrGo(AppRouter.tasks(widget.weddingPlanId));

  bool _askedMyAccess = false;

  /// RA-MO-207: without the task right the server lists no task at all, so
  /// a page opened from a notice after the owner took that right away read
  /// «هذي المهمة ما عاد موجودة». For a participant the missing task first
  /// asks their rights again: true when tasks are now closed to them, false
  /// while asking, null when the rights still open tasks (the task is gone).
  bool? _tasksClosedToMe(TaskTimelineProvider provider) {
    if (provider.loadErrorMessage != null) return null;
    final contexts = context.watch<AccountContextController?>();
    final selected = contexts?.selectedContext;
    if (contexts == null ||
        selected == null ||
        selected.weddingPlanId != widget.weddingPlanId ||
        selected.role == AccountContextRole.owner) {
      return null;
    }
    if (!selected.permissions.canManageTasks) return true;
    if (!_askedMyAccess) {
      _askedMyAccess = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(contexts.refresh());
      });
      return false;
    }
    return contexts.isRefreshing ? false : null;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TaskTimelineProvider>();
    final task = _task(provider);
    final closedToMe = task == null && !provider.isLoading
        ? _tasksClosedToMe(provider)
        : null;

    final Widget body;
    if (task == null && provider.isLoading) {
      body = const JourneyListState(
        phase: JourneyListPhase.loading,
        section: JourneySection.tasks,
      );
    } else if (closedToMe != null) {
      body = closedToMe
          ? JourneyListState(
              phase: JourneyListPhase.empty,
              section: JourneySection.tasks,
              emptyIcon: LucideIcons.lock,
              emptyTitle: 'المهام لم تعد مفتوحة لك',
              emptyMessage: 'تغيّرت صلاحيتك في هذه الخطة.',
              emptyAction: context.say('ارجع', 'ارجعي'),
              onEmptyAction: _back,
            )
          : const JourneyListState(
              phase: JourneyListPhase.loading,
              section: JourneySection.tasks,
            );
    } else if (task == null) {
      body = JourneyListState(
        phase: provider.loadErrorMessage == null
            ? JourneyListPhase.empty
            : JourneyListPhase.error,
        section: JourneySection.tasks,
        emptyIcon: LucideIcons.listChecks,
        emptyTitle: 'هذه المهمة لم تعد موجودة',
        emptyAction: context.say('ارجع', 'ارجعي'),
        onEmptyAction: _back,
        onRetry: () => provider.load(widget.weddingPlanId),
      );
    } else {
      body = _details(provider, task);
    }

    final open = task != null && task.isOpen;
    final canLink = context.watch<FinanceProvider?>()?.canViewMoney ?? false;
    return AarastScreenFrame(
      backgroundColor: AarastV3Color.canvas,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AarastV3Space.x4,
              AarastV3Space.x2,
              AarastV3Space.x2,
              0,
            ),
            child: JourneySubHeader(
              title: task?.title ?? 'المهمة',
              onBack: _back,
              trailing: task == null
                  ? null
                  : _TaskMenu(
                      open: open,
                      canLink: canLink,
                      disabled: provider.isSubmitting,
                      onSelected: (action) => _onMenu(provider, task, action),
                    ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: context.accent.primary,
              onRefresh: () => provider.load(widget.weddingPlanId),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: AarastV3Density.pageInsets,
                children: [body],
              ),
            ),
          ),
          if (task != null)
            Padding(
              padding: AarastV3Density.actionInsets,
              child: open
                  ? Row(
                      children: [
                        Expanded(
                          child: JourneyButton(
                            key: const ValueKey('task-detail-done'),
                            label: 'أنجزتها',
                            icon: LucideIcons.check,
                            // D180 (4): no green button; the plan's colour,
                            // green stays the done mark's (D187 success).
                            expand: true,
                            large: true,
                            loading: provider.isSubmitting,
                            onPressed: provider.isSubmitting
                                ? null
                                : () => _finish(provider, task),
                          ),
                        ),
                        const SizedBox(width: AarastV3Space.x2),
                        JourneyButton(
                          key: const ValueKey('task-detail-postpone'),
                          label: context.say('أجّلها', 'أجّليها'),
                          background: context.accent.primarySoft,
                          foreground: context.accent.primary,
                          large: true,
                          onPressed: provider.isSubmitting
                              ? null
                              : () => _postpone(provider, task),
                        ),
                      ],
                    )
                  : JourneyButton(
                      key: const ValueKey('task-detail-reopen'),
                      label: context.say('أعد فتحها', 'أعيدي فتحها'),
                      icon: LucideIcons.rotateCcw,
                      expand: true,
                      large: true,
                      onPressed: provider.isSubmitting
                          ? null
                          : () => _setStatus(provider, task, 'TODO'),
                    ),
            ),
        ],
      ),
    );
  }

  /// The selected path when a participant reads this plan; null for its
  /// owner and for a plan kept on this phone only.
  AccountContext? _participantReader() {
    final selected = context
        .watch<AccountContextController?>()
        ?.selectedContext;
    if (selected == null ||
        selected.weddingPlanId != widget.weddingPlanId ||
        selected.role == AccountContextRole.owner) {
      return null;
    }
    return selected;
  }

  Widget _details(TaskTimelineProvider provider, WeddingTask task) {
    final late = isTaskLate(task);
    final userId = context.watch<AuthController?>()?.user?.id;
    // NEW-962: a task with no one named is the owner's own, so the owner's
    // rule ([WeddingTask.isMineFor]) told a partner «أنت» for it. A
    // participant reads whose a task is from the server, and such a task
    // names the plan's owner («العريس»، «العروس»).
    final participant = _participantReader();
    final mine = participant == null
        ? task.isMineFor(userId)
        : task.isParticipantOwnFor(userId);
    // Mine to no account: no one is named on it.
    final ownersOwn = participant != null && !mine && task.isMineFor(null);
    final responsible = ownersOwn
        ? participant.planOwnerWord
        : task.responsibleLabel;
    final due = task.dueDate;
    // D11, RA-MO-25: whole days past, today counted in Sana'a.
    final lateDays = due == null ? 0 : -daysUntilPlanDay(due);
    final phone = task.responsiblePhone ?? task.assigneePhone;
    final steps = task.checklist;
    final fireworks = isFireworksTask(task);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (provider.loadErrorMessage != null || provider.isStale) ...[
          JourneyListNotice(
            offline: provider.loadErrorMessage == null,
            keepsChanges: true,
            onRetry: () => provider.load(widget.weddingPlanId),
          ),
          const SizedBox(height: AarastV3Space.x3),
        ],
        if (fireworks) ...[
          const _FireworksHero(),
          const SizedBox(height: AarastV3Space.x3),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (task.status == 'CANCELLED')
              const JourneyTag(
                label: 'ملغية',
                color: AarastV3Color.textMuted,
                soft: AarastV3Color.line,
              )
            else if (task.isDone)
              const JourneyTag(
                label: 'منجزة',
                color: AarastV3Color.mint,
                soft: AarastV3Color.mintSoft,
              )
            else if (late)
              JourneyTag(
                label: 'متأخرة ${arabicDays(lateDays)}',
                color: AarastV3Color.danger,
                soft: AarastV3Color.dangerSoft,
              ),
            JourneyTag(
              label: mine ? 'لك' : arabicFor(responsible),
              color: context.accent.primary,
              soft: context.accent.primarySoft,
            ),
            if (task.isPrivate)
              const JourneyTag(
                label: 'لا يراها غيرك',
                color: AarastV3Color.textMuted,
                soft: AarastV3Color.line,
              ),
          ],
        ),
        const SizedBox(height: AarastV3Space.x3),
        JourneyBox(
          padding: const EdgeInsets.symmetric(
            horizontal: AarastV3Space.x4,
            vertical: AarastV3Space.x2,
          ),
          child: Column(
            children: [
              _Fact(
                icon: LucideIcons.calendarDays,
                label: 'الموعد',
                value: due == null
                    ? 'بدون موعد'
                    : late
                    ? 'كان ${formatArabicDayMonth(due)}'
                    : formatArabicWeekdayDayMonth(due),
              ),
              _Fact(
                icon: LucideIcons.user,
                label: 'المسؤول',
                value: mine
                    ? context.say('أنت', 'أنتِ')
                    : ownersOwn
                    ? responsible
                    : task.directionalResponsibleLabel,
              ),
              if (task.reminderAt != null)
                _Fact(
                  icon: LucideIcons.bellRing,
                  label: 'ذكّرني',
                  value: _reminderWords(task.reminderAt!),
                ),
              if (task.hasDescription)
                _Fact(
                  icon: LucideIcons.fileText,
                  label: 'ملاحظة',
                  value: task.description!.trim(),
                ),
              if (task.linkedBudgetCategoryId != null ||
                  task.linkedCostId != null)
                _TaskLinkRow(task: task, itemName: _itemName(task)),
            ],
          ),
        ),
        if (task.isOpen)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Wrap(
              spacing: AarastV3Space.x3,
              children: [
                JourneyTextAction(
                  key: const ValueKey('task-detail-reminder'),
                  label: task.reminderAt == null
                      ? context.say('ذكّرني في وقت', 'ذكّرني في وقت')
                      : context.say('غيّر التذكير', 'غيّري التذكير'),
                  // In the plan's colour, as the app's other text actions:
                  // grey, it read as a note under the facts (2026-12-06).
                  color: context.accent.primary,
                  onPressed: provider.isSubmitting
                      ? null
                      : () => _pickReminder(provider, task),
                ),
                // RA-MO-186: a reminder could be set and moved, never
                // taken off (the code said «clearing it removes the
                // reminder» and nothing cleared it).
                if (task.reminderAt != null)
                  JourneyTextAction(
                    key: const ValueKey('task-detail-reminder-remove'),
                    label: context.say('أزل التذكير', 'أزيلي التذكير'),
                    color: AarastV3Color.textMuted,
                    onPressed: provider.isSubmitting
                        ? null
                        : () => _removeReminder(provider, task),
                  ),
              ],
            ),
          ),
        if (steps.isNotEmpty) ...[
          const SizedBox(height: AarastV3Space.x3),
          JourneyBox(
            key: const ValueKey('task-steps-progress'),
            color: context.accent.primarySoft,
            padding: const EdgeInsets.all(AarastV3Space.x4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    task.checklistDoneCount == steps.length
                        ? 'كل الخطوات منجزة'
                        : '${task.checklistDoneCount} من ${steps.length} جاهزة',
                    style: JourneyType.of(
                      JourneyType.lead,
                      weight: JourneyType.bold,
                      color: context.accent.primary,
                    ),
                  ),
                ),
                JourneyIconTile(
                  icon: LucideIcons.listChecks,
                  color: AarastV3Color.onPrimary,
                  soft: context.accent.primary,
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AarastV3Space.x2),
        TaskChecklistSection(
          items: steps,
          saving: provider.isSavingChecklist,
          errorMessage: provider.checklistErrorFor(task.id),
          taskCategory: task.taskCategory,
          onAdd: (title) => provider.addChecklistItem(task, title),
          onToggle: (item, done) =>
              provider.updateChecklistItem(task, item, isDone: done),
          onRename: (item, title) =>
              provider.updateChecklistItem(task, item, title: title),
          onRemove: (item) => provider.removeChecklistItem(task, item),
        ),
        if (fireworks) ...[
          const SizedBox(height: AarastV3Space.x3),
          const JourneyNote(
            key: ValueKey('task-fireworks-safety'),
            text:
                'واحد فقط يشعلها، والأطفال بعيدون. انتبهوا للعيون والأيدي، '
                'ففرحتك لا تستحق إصابة.',
            icon: LucideIcons.shieldAlert,
            color: AarastV3Color.danger,
            soft: AarastV3Color.dangerSoft,
          ),
        ],
        if (!mine && phone != null && phone.trim().isNotEmpty) ...[
          const SizedBox(height: AarastV3Space.x2),
          _ContactCard(
            name: task.responsibleLabel,
            phone: phone,
            onCall: () => openFromPhone(context, phoneCallUri(phone)),
            // The task goes written, read when tapped (D04: who sends it,
            // the plan, the day, the note).
            onWhatsApp: whatsAppChatUri(phone) == null
                ? null
                : () => openFromPhone(
                    context,
                    whatsAppMessageUri(phone, _message(task)),
                  ),
            onSms: smsMessageUri(phone, '') == null
                ? null
                : () => openFromPhone(
                    context,
                    smsMessageUri(phone, _message(task)),
                  ),
          ),
        ] else if (!mine && !ownersOwn && !task.hasResponsibleParticipant) ...[
          // A member's number is their account's; a named person's is
          // written in «لمين؟», where «أضف رقمه» leads.
          const SizedBox(height: AarastV3Space.x2),
          _NoPhoneNote(
            name: task.responsibleLabel,
            onAdd: () => _onMenu(provider, task, _TaskAction.edit),
          ),
        ],
      ],
    );
  }

  String _message(WeddingTask task) => taskMessageText(
    title: task.title,
    dueDate: task.dueDate,
    note: task.description,
    planTitle: taskPlanTitle(context, widget.weddingPlanId),
    senderName: context.read<AuthController?>()?.user?.name,
  );

  void _pulse(TaskTimelineProvider provider) {
    publishTaskPlanPulse(
      context,
      weddingPlanId: widget.weddingPlanId,
      summary: provider.summary,
    );
  }

  Future<void> _finish(TaskTimelineProvider provider, WeddingTask task) async {
    final ok = await provider.markTaskDone(widget.weddingPlanId, task);
    if (!mounted) return;
    if (!ok) {
      AarastToast.showError(
        context,
        provider.errorMessage ?? 'لم نتمكن من إنجاز المهمة',
      );
      return;
    }
    _pulse(provider);
    AarastToast.showSuccess(context, 'أُنجزت ${task.title}');
    _back();
  }

  Future<void> _setStatus(
    TaskTimelineProvider provider,
    WeddingTask task,
    String status,
  ) async {
    final ok = await provider.updateTaskStatus(
      widget.weddingPlanId,
      task,
      status,
    );
    if (!mounted) return;
    if (ok) {
      _pulse(provider);
    } else {
      AarastToast.showError(
        context,
        provider.errorMessage ?? 'لم نتمكن من حفظ التغيير',
      );
    }
  }

  Future<void> _reschedule(
    TaskTimelineProvider provider,
    WeddingTask task,
    DateTime date,
  ) async {
    final ok = await provider.rescheduleTask(widget.weddingPlanId, task, date);
    if (!mounted) return;
    if (ok) {
      _pulse(provider);
      AarastToast.showSuccess(
        context,
        'صار موعدها ${formatArabicWeekdayDayMonth(date)}',
      );
    } else {
      AarastToast.showError(
        context,
        provider.errorMessage ?? 'لم نتمكن من تغيير الموعد',
      );
    }
  }

  Future<void> _postpone(
    TaskTimelineProvider provider,
    WeddingTask task,
  ) async {
    final date = await showTaskPostponeSheet(context, task);
    if (date == null || !mounted) return;
    await _reschedule(provider, task, date);
  }

  Future<void> _pickDate(
    TaskTimelineProvider provider,
    WeddingTask task,
  ) async {
    final date = await pickTaskDate(context, initial: task.dueDate);
    if (date == null || !mounted) return;
    await _reschedule(provider, task, date);
  }

  /// The linked item's name, once this plan's money is read.
  String? _itemName(WeddingTask task) {
    final finance = context.watch<FinanceProvider?>();
    if (finance?.loadedPlanId != widget.weddingPlanId) return null;
    return finance!.summary.categories
        .where((item) => item.categoryId == task.linkedBudgetCategoryId)
        .firstOrNull
        ?.name;
  }

  Future<void> _link(TaskTimelineProvider provider, WeddingTask task) async {
    final finance = context.read<FinanceProvider>();
    if (finance.loadedPlanId != widget.weddingPlanId) {
      await finance.loadMoney(widget.weddingPlanId);
    }
    if (!mounted) return;
    // RA-MO-200: a failed read opened the sheet on another plan's items or
    // none, with no word.
    if (finance.loadedPlanId != widget.weddingPlanId) {
      AarastToast.showError(
        context,
        finance.loadErrorMessage ?? 'لم نتمكن من قراءة بنود المال الآن',
      );
      return;
    }
    final wasOpen = task.isOpen;
    final choice = await showTaskLinkSheet(
      context,
      finance: finance,
      task: task,
    );
    if (choice == null || !mounted) return;
    final saved = await provider.linkTask(
      widget.weddingPlanId,
      task,
      budgetCategoryId: choice.budgetCategoryId,
      scheduleId: choice.scheduleId,
    );
    if (!mounted) return;
    if (saved) {
      _pulse(provider);
      // RA-MO-200: an item already booked ends the task as it is linked
      // (the server's rule); the task closed with no word.
      final now = provider.tasks.where((item) => item.id == task.id);
      if (wasOpen && now.isNotEmpty && now.first.isDone) {
        AarastToast.showSuccess(
          context,
          'البند محجوز من قبل، فأُنجزت المهمة فورًا',
        );
      }
    } else {
      AarastToast.showError(
        context,
        provider.errorMessage ?? 'لم نتمكن من ربط المهمة',
      );
    }
  }

  Future<void> _onMenu(
    TaskTimelineProvider provider,
    WeddingTask task,
    _TaskAction action,
  ) async {
    switch (action) {
      case _TaskAction.handOver:
      case _TaskAction.edit:
        await context.push(
          AppRouter.editTask(
            widget.weddingPlanId,
            task.id,
            handOver: action == _TaskAction.handOver,
          ),
          extra: task,
        );
      case _TaskAction.moveDate:
        await _pickDate(provider, task);
      case _TaskAction.link:
        await _link(provider, task);
      case _TaskAction.reopen:
        await _setStatus(provider, task, 'TODO');
      case _TaskAction.cancel:
        await _setStatus(provider, task, 'CANCELLED');
      case _TaskAction.delete:
        final confirmed = await showJourneySheet<bool>(
          context: context,
          builder: (_) => _DeleteSheet(title: task.title, open: task.isOpen),
        );
        if (confirmed != true || !mounted) return;
        final deleted = await provider.deleteTask(
          widget.weddingPlanId,
          task.id,
        );
        if (!mounted) return;
        if (!deleted) {
          AarastToast.showError(
            context,
            provider.errorMessage ?? 'لم نتمكن من حذف المهمة',
          );
          return;
        }
        _pulse(provider);
        AarastToast.showSuccess(context, 'حُذفت المهمة');
        _back();
    }
  }
}
