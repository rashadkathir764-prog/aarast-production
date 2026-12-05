import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/phone/phone_links.dart';
import '../../../core/preferences/device_preferences.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/utils/arabic_count.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/utils/facts_line.dart';
import '../../../core/utils/hijri_date.dart';
import '../../../core/utils/name_letter.dart';
import '../../../core/utils/money_formatters.dart' show fullMoneyParts;
import '../../../core/utils/plan_day.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../../account_contexts/account_contexts_api.dart'
    show
        AccountContext,
        AccountContextController,
        AccountContextPermissionChange,
        AccountContextPersona,
        AccountContextRole;
import '../../auth/auth_api.dart' show AuthController;
import '../../sharing/sharing_api.dart' show participantRoleTag;
import '../../tasks/tasks_api.dart'
    show TaskTimelineProvider, WeddingTask, taskCategoryIcon, taskWhenLabel;
import '../../wedding_day/wedding_day_api.dart' show PlanEventsProvider;
import '../providers/dashboard_summary_provider.dart';
import '../providers/plan_read_view_provider.dart';
import '../utils/plan_pulse_sync.dart';
import '../widgets/plan_assistant_entry.dart';

part 'participant_home_screen.cards.dart';

/// x06 «رئيسية المساعد» (q17 in a bride's plan, q18 on the day, q12 after
/// a change of rights): the plan's day, the participant's next task, the
/// rest of their tasks, and nothing of the money they cannot see.
class ParticipantHomeScreen extends StatefulWidget {
  const ParticipantHomeScreen({required this.weddingPlanId, super.key});

  final String weddingPlanId;

  @override
  State<ParticipantHomeScreen> createState() => _ParticipantHomeScreenState();
}

class _ParticipantHomeScreenState extends State<ParticipantHomeScreen> {
  /// q12, kept for this visit once taken from the controller.
  AccountContextPermissionChange? _change;
  bool _takingChange = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  /// The summary's holder the last load was asked of. The plan's holders
  /// are made again when the account's context is settled (a session
  /// restored at the app's start): a read asked of the old one is dropped
  /// with it, and the new one would stay empty, the home loading for ever
  /// (the owner's home read «ما عندك خطة بعد» by the same race).
  DashboardSummaryProvider? _askedOf;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final holder = Provider.of<DashboardSummaryProvider>(context);
    final asked = _askedOf;
    if (asked == null || identical(asked, holder)) return;
    _askedOf = holder;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    final selected = context.read<AccountContextController>().selectedContext;
    final canTasks = selected?.permissions.canManageTasks == true;
    final holder = context.read<DashboardSummaryProvider>();
    _askedOf = holder;
    await Future.wait([
      holder.loadDashboard(widget.weddingPlanId),
      if (canTasks)
        ?context.read<TaskTimelineProvider?>()?.load(widget.weddingPlanId)
      // D52: whoever only follows the plan reads the plan's tasks.
      else if (selected?.permissions.canViewPlan == true)
        ?context.read<PlanReadViewProvider?>()?.load(widget.weddingPlanId),
      // q18's programme (D65): every member reads the plan's events.
      ?context.read<PlanEventsProvider?>()?.load(widget.weddingPlanId),
    ]);
  }

  /// Pulling the page asks the server again what this participant may do.
  Future<void> _refresh() async {
    await context.read<AccountContextController>().refresh();
    await _load();
  }

  void _takeChange(AccountContextController controller, String contextKey) {
    if (_takingChange ||
        controller.permissionChange?.contextKey != contextKey) {
      return;
    }
    _takingChange = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _takingChange = false;
      if (!mounted) return;
      final change = controller.takePermissionChange();
      if (change != null) setState(() => _change = change);
    });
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
    publishTaskPlanPulse(
      context,
      weddingPlanId: widget.weddingPlanId,
      summary: provider.summary,
    );
    AarastToast.showSuccess(context, 'أُنجزت ${task.title}');
  }

  /// D52, x06 without its controls: for whoever only follows the plan, the
  /// plan's nearest open task with who does it, then the next few, and how
  /// many of the plan's tasks are done. Nothing here opens or finishes one.
  List<Widget> _planTasks(BuildContext context, _PlanVoice voice) {
    final plan = context.watch<PlanReadViewProvider?>();
    final view = plan?.viewOf(widget.weddingPlanId);
    if (view == null) {
      final failed = plan?.errorMessage != null && plan?.isLoading != true;
      return [
        const SizedBox(height: AarastV3Space.x3),
        JourneyListState(
          phase: failed ? JourneyListPhase.error : JourneyListPhase.loading,
          section: JourneySection.tasks,
          onRetry: failed ? _load : null,
        ),
      ];
    }
    final open = [
      for (final task in view.tasks)
        if (!task.isDone) task,
    ];
    if (open.isEmpty) {
      return [
        const SizedBox(height: AarastV3Space.x3),
        JourneyNote(
          key: const ValueKey('participant-plan-all-done'),
          text: view.tasksTotal == 0
              ? 'لا مهام في الخطة بعد.'
              : 'أُنجزت كل مهام الخطة.',
          icon: LucideIcons.listChecks,
          color: AarastV3Color.brandAccentStrong,
          soft: AarastV3Color.brandAccentSoft,
        ),
      ];
    }
    final next = open.first;
    final rest = open.skip(1).take(3).toList();
    // p10: «الخطوة الجاية: حدد موعد عقد القران» read as an order to someone
    // who cannot act on it; the heading says whose step it is.
    final who = next.whoLine(ownerWord: voice.owner);
    final doer = who != null && who.startsWith('على ')
        ? who.substring(4)
        : null;
    return [
      const SizedBox(height: AarastV3Space.x3),
      _NextTaskCard(
        task: next.toTask(),
        heading: doer == null ? null : 'الخطوة التالية عند $doer',
        who: doer == null ? who : null,
      ),
      JourneySectionTitle(
        'مهام الخطة',
        action: 'أُنجز ${view.tasksDone} من ${view.tasksTotal}',
        actionColor: voice.accent,
      ),
      if (rest.isNotEmpty)
        JourneyList(
          children: [
            for (final task in rest)
              _TaskLine(
                key: ValueKey('participant-plan-task-${task.id}'),
                task: task.toTask(),
                subtitle: factsLine([
                  taskWhenLabel(task.toTask()),
                  ?task.whoLine(ownerWord: voice.owner),
                ]),
              ),
          ],
        ),
    ];
  }

  void _openTask(WeddingTask task) => context.push(
    AppRouter.taskDetails(widget.weddingPlanId, task.id),
    extra: task,
  );

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AccountContextController>();
    final selected = controller.selectedContext;
    if (selected == null || selected.weddingPlanId != widget.weddingPlanId) {
      return const SizedBox.shrink();
    }
    _takeChange(controller, selected.contextKey);

    final dashboard = context.watch<DashboardSummaryProvider>();
    final summary = dashboard.summary?.planId == widget.weddingPlanId
        ? dashboard.summary
        : null;
    final user = context.watch<AuthController?>()?.user;
    final showHijri = context.watch<DevicePreferences?>()?.showHijri ?? true;
    final voice = _PlanVoice.of(selected);
    final canTasks = selected.permissions.canManageTasks;
    final taskProvider = canTasks
        ? context.watch<TaskTimelineProvider?>()
        : null;
    // The reader's own tasks; a partner is sent all the plan's.
    final tasks = [
      for (final task in taskProvider?.tasks ?? const <WeddingTask>[])
        if (task.weddingPlanId == widget.weddingPlanId &&
            task.status != 'CANCELLED' &&
            task.isParticipantOwnFor(user?.id))
          task,
    ];
    final open = tasks.where((task) => !task.isDone).toList()..sort(_byDue);

    final now = appNow();
    final date = summary?.weddingDate;
    // D11: from today in Sana'a, as the server counts (RA-MO-20); from the
    // date first, since an old copy of the summary holds an old count
    // (RA-MO-154).
    final days = date == null
        ? summary?.daysRemaining
        : daysUntilPlanDay(date, now: now);
    final weddingDay = date != null && days == 0;
    final title = (summary?.title ?? selected.displayName).trim();
    final role = summary?.permissions.role;
    // The other side of the couple taking part in this plan (D112, Q-18).
    final partner = role == 'GROOM' || role == 'BRIDE';
    // RA-MO-356 (Q-18): the partner's wedding is theirs too: the week's
    // programme as on the owner's home. Not on a memory.
    final partnerWeek =
        partner &&
        !selected.isOwnerMemory &&
        date != null &&
        days != null &&
        days > 0 &&
        days <= weddingWeekDays;

    final children = <Widget>[
      _Greeting(
        name: user?.name ?? '',
        planTitle: title,
        // B5: the role is said to the participant as who they are. D112
        // (Q-21): the plan's owner reading it in the memories is told the
        // plan's state instead («أنت مشارك» was said to them).
        // NEW-966: the role comes with the summary; before it, the default
        // («أنت مشارك») was said to a viewer, so nothing is said.
        roleTag: selected.isOwnerMemory
            ? 'في الذكريات'
            : role == null
            ? null
            : participantRoleTag(
                role,
                feminine: context.journeyProfile.feminine,
              ),
        voice: voice,
        unread: summary?.unreadNotificationsCount ?? 0,
        // As the owner's home: the bell's dot is the summary's count, so the
        // summary is read again on the way back (RA-MO-149).
        onNotifications: () async {
          final summaries = context.read<DashboardSummaryProvider>();
          await context.push(AppRouter.planNotifications(widget.weddingPlanId));
          if (!mounted) return;
          await summaries.loadDashboard(widget.weddingPlanId);
        },
        onProfile: () => context.push(AppRouter.more),
      ),
      const SizedBox(height: AarastV3Space.x3),
      // D112 (Q-18): the partner asks the assistant from their home, as the
      // owner does. The entry takes no room unless the server allows it.
      if (summary != null && partner)
        PlanAssistantEntry(
          key: const ValueKey('participant-assistant-entry'),
          weddingPlanId: widget.weddingPlanId,
        ),
      // D91, D112 (Q-17): the phone's copy, and said so, as on the owner's
      // home (RA-MO-144). Whoever may change something reads that their
      // changes are kept; whoever only follows reads «تشوف بس».
      if (summary != null && dashboard.isStale) ...[
        JourneyListNotice(
          key: const ValueKey('participant-home-stale'),
          offline: true,
          keepsChanges:
              selected.permissions.canManageTasks ||
              selected.permissions.canManageGuests ||
              selected.permissions.canManageProviders ||
              selected.permissions.canManageMoney,
        ),
        const SizedBox(height: AarastV3Space.x3),
      ],
    ];

    if (summary == null) {
      children.add(
        dashboard.isLoading || dashboard.errorMessage == null
            ? const JourneyListState(
                phase: JourneyListPhase.loading,
                section: JourneySection.home,
              )
            : JourneyListState(
                phase: JourneyListPhase.error,
                section: JourneySection.home,
                onRetry: _load,
              ),
      );
    } else {
      children.add(
        weddingDay
            ? _DayHero(
                title: title,
                date: date,
                showHijri: showHijri,
                voice: voice,
              )
            : _CountHero(date: date, days: days, voice: voice),
      );
      final change = _change;
      if (change != null) {
        children.addAll([
          const SizedBox(height: AarastV3Space.x3),
          _ChangeCard(change: change, voice: voice),
        ]);
      }
      if (weddingDay && canTasks) {
        final todays = tasks.where((task) => _onTheDay(task, now)).toList();
        if (todays.isNotEmpty) {
          children.addAll([
            const JourneySectionTitle('عليك اليوم'),
            JourneyList(
              children: [
                for (final task in todays)
                  _TaskLine(
                    key: ValueKey('participant-today-${task.id}'),
                    task: task,
                    trailing: task.isDone
                        ? const JourneyTag(
                            label: 'منجزة',
                            color: AarastV3Color.mint,
                            soft: AarastV3Color.mintSoft,
                          )
                        : JourneyButton(
                            key: ValueKey('participant-today-done-${task.id}'),
                            label: context.say('أنجزتها', 'أنجزتِها'),
                            background: voice.soft,
                            foreground: voice.accent,
                            onPressed: taskProvider!.isSubmitting
                                ? null
                                : () => _finish(taskProvider, task),
                          ),
                    onTap: () => _openTask(task),
                  ),
              ],
            ),
          ]);
        }
      } else if (canTasks && open.isNotEmpty) {
        final next = open.first;
        final rest = open.skip(1).toList();
        children.addAll([
          const SizedBox(height: AarastV3Space.x3),
          _NextTaskCard(
            task: next,
            who: next.assigneeUserId != null && next.assigneeUserId == user?.id
                ? 'هذه المهمة عليك'
                : null,
            busy: taskProvider!.isSubmitting,
            onDone: () => _finish(taskProvider, next),
            onOpen: () => _openTask(next),
          ),
          if (rest.isNotEmpty) ...[
            // p09: «مهامك 3» stood over two rows, the third being the step
            // above; the count is what the section lists.
            JourneySectionTitle(
              'بقية مهامك',
              action: '${rest.length}',
              actionColor: voice.accent,
            ),
            JourneyList(
              children: [
                for (final task in rest)
                  _TaskLine(
                    key: ValueKey('participant-task-${task.id}'),
                    task: task,
                    onTap: () => _openTask(task),
                  ),
              ],
            ),
          ],
        ]);
      } else if (canTasks &&
          taskProvider != null &&
          !taskProvider.isLoading &&
          taskProvider.loadErrorMessage == null) {
        children.addAll([
          const SizedBox(height: AarastV3Space.x3),
          const JourneyNote(
            key: ValueKey('participant-no-tasks'),
            text: 'لا مهام عليك الآن. حين تُسند إليك مهمة تظهر هنا.',
            icon: LucideIcons.listChecks,
            color: AarastV3Color.brandAccentStrong,
            soft: AarastV3Color.brandAccentSoft,
          ),
        ]);
      } else if (!canTasks && selected.permissions.canViewPlan) {
        children.addAll(_planTasks(context, voice));
      }
      // b04 «برنامج الأسبوع» for the partner (Q-18), as y06 lists it.
      if (partnerWeek) {
        final view = context.watch<PlanEventsProvider?>()?.viewOf(
          widget.weddingPlanId,
        );
        final program = view?.weekOf(date);
        if (program != null && program.isNotEmpty) {
          children.addAll([
            const JourneySectionTitle('برنامج الأسبوع'),
            JourneyList(
              key: const ValueKey('participant-week-program'),
              children: [
                for (final event in program)
                  JourneyListRow(
                    icon: event.type.icon,
                    color: voice.accent,
                    soft: voice.soft,
                    title: event.nameIn(context.journeyProfile, view!.items),
                    subtitle: factsLine([
                      formatArabicWeekday(event.date!),
                      ?event.placeLabel,
                    ]),
                  ),
              ],
            ),
          ]);
        }
      }
      // q18 «برنامج اليوم»: the day's events, read by every member (D52, D65).
      if (weddingDay) {
        final view = context.watch<PlanEventsProvider?>()?.viewOf(
          widget.weddingPlanId,
        );
        final program = view?.dayOf(date);
        if (program != null && program.isNotEmpty) {
          children.addAll([
            const JourneySectionTitle('برنامج اليوم'),
            JourneyList(
              key: const ValueKey('participant-day-program'),
              children: [
                for (final event in program)
                  JourneyListRow(
                    icon: event.type.icon,
                    color: voice.accent,
                    soft: voice.soft,
                    title: event.nameIn(context.journeyProfile, view!.items),
                    subtitle: factsLine([?event.timeLabel, ?event.placeLabel]),
                  ),
              ],
            ),
          ]);
        }
      }
      // D112 (Q-18): the partner reads the money from their home, one line
      // that opens the money. Its figure is what is still unpaid in the
      // plan, said so («باقي ما اندفع»), not a share of it.
      if (partner && selected.permissions.canViewMoney) {
        final unpaid = double.tryParse(summary.outstandingForDisplay ?? '');
        final hidden =
            context.watch<DevicePreferences?>()?.hideAmounts ?? false;
        children.addAll([
          const SizedBox(height: AarastV3Space.x3),
          JourneyList(
            children: [
              JourneyListRow(
                key: const ValueKey('participant-partner-money'),
                icon: LucideIcons.wallet,
                color: voice.accent,
                soft: voice.soft,
                title: 'المال',
                subtitle: unpaid == null
                    ? context.say('افتح المال', 'افتحي المال')
                    : hidden
                    ? 'المتبقي للدفع ••••'
                    : 'المتبقي للدفع ${fullMoneyParts(unpaid, currencyCode: summary.currency).plainText}',
                trailing: const Icon(
                  LucideIcons.chevronLeft,
                  size: AarastV3Icon.md,
                  color: AarastV3Color.textFaint,
                ),
                onTap: () => context.go(AppRouter.money(widget.weddingPlanId)),
              ),
            ],
          ),
        ]);
      }
      // q17 (the bride's plan) and q09 (the groom's plan read by a woman):
      // the plan keeps its owner's colours, and the reader has her own plan.
      // RA-MO-339: the way to the reader's own plan is said to every reader,
      // a man in a groom's plan too; the colours are said only where they are
      // not the reader's own.
      final colours = voice.bride
          ? 'الخطة بألوان صاحبتها.'
          : context.journeyProfile.feminine
          ? 'الخطة بألوان صاحبها.'
          : '';
      // The way to «حسابي» is said only to whoever has a plan of his own
      // there; «لو عندك خطة» was said to a father who has none.
      final ownPlan = controller.contexts.any(
        (path) =>
            path.isPlan &&
            path.role == AccountContextRole.owner &&
            path.weddingPlanId != widget.weddingPlanId,
      );
      final switchHint = ownPlan
          ? context.say(
              'يمكنك التبديل إلى خطتك من «حسابي».',
              'يمكنكِ التبديل إلى خطتكِ من «حسابي».',
            )
          : '';
      final note = [
        if (colours.isNotEmpty) colours,
        if (switchHint.isNotEmpty) switchHint,
      ].join(' ');
      if (note.isNotEmpty) {
        children.addAll([
          const SizedBox(height: AarastV3Space.x3),
          JourneyNote(
            key: ValueKey(
              colours.isEmpty
                  ? 'participant-switch-hint'
                  : 'participant-owner-colours',
            ),
            text: note,
            icon: LucideIcons.palette,
            color: voice.accent,
            soft: voice.soft,
          ),
        ]);
      }
      if (colours.isEmpty && !selected.permissions.canViewMoney) {
        children.addAll([
          const SizedBox(height: AarastV3Space.x3),
          // «المال مخفي عنك» read as a secret kept from him; the money is
          // simply the owner's.
          JourneyNote(
            key: const ValueKey('participant-money-hidden'),
            text: 'المال عند ${voice.owner}.',
            icon: LucideIcons.lock,
            color: AarastV3Color.textMuted,
            soft: AarastV3Color.paper,
          ),
        ]);
      }
    }

    return AarastScreenFrame(
      backgroundColor: AarastV3Color.canvas,
      child: RefreshIndicator(
        color: voice.accent,
        onRefresh: _refresh,
        child: ListView(
          key: const ValueKey('participant-home'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AarastV3Density.pageInsets,
          children: children,
        ),
      ),
    );
  }
}

/// «عليك اليوم»: due today in Sana'a (D11), as the day hero above it counts.
/// It compared with the phone's own date, so a phone on another clock read
/// a different «today» from the hero for three hours each night.
bool _isOn(WeddingTask task, DateTime now) {
  final due = task.dueDate;
  return due != null && daysUntilPlanDay(due, now: now) == 0;
}

/// What «عليك اليوم» lists on the wedding day: the day's own tasks, done
/// or not, and whatever is still open from before it or has no date. The
/// day's home showed today's tasks alone, so a task late by a day, or one
/// given without a date, left the home on the one day it could not wait.
/// A task dated after the day stays in the tasks tab.
bool _onTheDay(WeddingTask task, DateTime now) {
  if (_isOn(task, now)) return true;
  if (task.isDone) return false;
  final due = task.dueDate;
  return due == null || daysUntilPlanDay(due, now: now) < 0;
}

int _byDue(WeddingTask a, WeddingTask b) {
  final first = a.dueDate;
  final second = b.dueDate;
  if (first == null && second == null) return 0;
  if (first == null) return 1;
  if (second == null) return -1;
  return first.compareTo(second);
}

/// How the plan speaks: in a bride's plan her colour and a feminine voice
/// (q17), otherwise the groom's teal.
class _PlanVoice {
  const _PlanVoice({
    required this.bride,
    required this.owner,
    required this.accent,
    required this.soft,
  });

  factory _PlanVoice.of(AccountContext selected) {
    final bride = selected.persona == AccountContextPersona.bride;
    return _PlanVoice(
      bride: bride,
      owner: selected.planOwnerWord,
      accent: bride ? AarastV3Color.rose : AarastV3Color.primary,
      soft: bride ? AarastV3Color.roseSoft : AarastV3Color.primarySoft,
    );
  }

  final bool bride;

  /// «العريس», «العروسة»: the plan's owner, whose name is not sent.
  final String owner;
  final Color accent;
  final Color soft;

  /// «فتح», «فتحت»: the owner's verb.
  String verb(String masculine, String feminine) =>
      bride ? feminine : masculine;
}
