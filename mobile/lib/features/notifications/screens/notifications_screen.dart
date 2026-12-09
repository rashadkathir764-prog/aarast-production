import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_feature_flags.dart';
import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/utils/app_clock.dart';
import '../../../core/utils/plan_day.dart';
import '../../../core/utils/arabic_count.dart';
import '../../../core/utils/arabic_date_formatter.dart';
import '../../../core/widgets/aarast_toast.dart';
import '../../../core/widgets/aarast_ui.dart';
import '../../account_contexts/account_contexts_api.dart'
    show AccountContextController, AccountContextRole;
import '../../auth/auth_api.dart' show AuthActionGuard, AuthGatePanel;
import '../../finance/finance_api.dart' show FinanceProvider;
import '../models/aarast_notification.dart';
import '../providers/notifications_provider.dart';
import '../utils/notice_open_lines.dart';
import '../utils/notification_route_policy.dart';
import '../utils/notification_line.dart';

/// A fixed dimension of this layout, not a spacing step (D74).
const _notificationsEmptyTop = 60.0;

/// A fixed dimension of this layout, not a spacing step (D74).
const _notificationsSkeletonRow = 90.0;

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    this.weddingPlanId,
    this.openNotificationId,
    this.clock,
    super.key,
  });

  final String? weddingPlanId;

  /// The notice a push tap named: looked up by its id (wherever it is in
  /// the list) and opened through the same guards as a tap on its row, in
  /// its own plan when it is another of the account's. A notice gone says
  /// so in one line; one whose target the guards refuse leaves the inbox as
  /// it is.
  final String? openNotificationId;

  /// The time the «when» labels and groups are read against; the device
  /// clock unless a caller (a golden) pins it.
  final DateTime Function()? clock;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _isCheckingAccount = true;
  bool _showLoginGate = false;
  bool _suppressAccountData = false;

  bool get _isLocalPlanNotifications =>
      widget.weddingPlanId != null &&
      AuthActionGuard.isLocalGuestPlanId(widget.weddingPlanId);

  /// q21: a participant reads one plan's notices, plainly, under its name.
  String? _participantPlanTitle(BuildContext context) {
    final selected = context
        .watch<AccountContextController?>()
        ?.selectedContext;
    final planId = widget.weddingPlanId;
    if (planId == null ||
        selected?.role != AccountContextRole.contributor ||
        selected?.weddingPlanId != planId) {
      return null;
    }
    return selected!.displayName;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _load();
    });
  }

  /// The store this inbox is on the screen of: a notice that arrives
  /// meanwhile reads the list again (the store is the plan's, and changes
  /// with it).
  NotificationsProvider? _shownOn;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final store = context.read<NotificationsProvider>();
    if (identical(store, _shownOn)) return;
    _shownOn?.inboxClosed();
    _shownOn = store..inboxOpened();
  }

  @override
  void dispose() {
    _shownOn?.inboxClosed();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant NotificationsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Review 2026-12-09: a second push tapped while the inbox is on the
    // screen names another notice; it opens as the first one did.
    final newNotice =
        widget.openNotificationId != null &&
        widget.openNotificationId != oldWidget.openNotificationId;
    if (newNotice) _requestedNotificationOpened = false;
    if (oldWidget.weddingPlanId != widget.weddingPlanId || newNotice) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _load();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationsProvider>();
    final suppressData = _isLocalPlanNotifications || _suppressAccountData;
    final notifications = suppressData
        ? const <AarastNotification>[]
        : provider.notifications;
    final unreadInList = notifications.where((item) => item.isUnread).length;
    final participantPlan = _participantPlanTitle(context);

    return AarastScreenFrame(
      backgroundColor: AarastV3Color.canvas,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AarastV3Space.x4,
              AarastV3Space.x2,
              AarastV3Space.x4,
              0,
            ),
            child: JourneySubHeader(
              title: 'الإشعارات',
              // The count of unread matters more than a fixed description.
              subtitle: participantPlan != null
                  ? 'من $participantPlan'
                  : unreadInList > 0
                  ? '$unreadInList غير مقروءة'
                  : widget.weddingPlanId == null
                  ? 'كل إشعارات الحساب المحفوظة'
                  : 'إشعارات الخطة المحفوظة',
              trailing: participantPlan == null && unreadInList > 0
                  ? JourneyTextAction(
                      label: 'قراءة الكل',
                      color: context.accent.primary,
                      onPressed: provider.isSubmitting
                          ? null
                          : () => _markAllRead(provider),
                    )
                  : null,
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: context.accent.primary,
              onRefresh: _load,
              child: _body(
                provider,
                notifications: notifications,
                participant: participantPlan != null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(
    NotificationsProvider provider, {
    required List<AarastNotification> notifications,
    bool participant = false,
  }) {
    final suppressData = _isLocalPlanNotifications || _suppressAccountData;

    if (!_isLocalPlanNotifications && _isCheckingAccount) {
      return AarastSkeleton.list(
        rows: 6,
        rowHeight: 84,
        withHeader: false,
        padding: const EdgeInsets.fromLTRB(
          0,
          AarastV3Space.x2,
          0,
          AarastV3Space.x6,
        ),
      );
    }

    if (!_isLocalPlanNotifications && _showLoginGate) {
      return AuthGatePanel(
        title: context.say(
          'سجّل الدخول لعرض الإشعارات',
          'سجّلي الدخول لعرض الإشعارات',
        ),
        body:
            'الإشعارات مرتبطة بحسابك وخططك المحفوظة، لذلك نعرضها بعد تسجيل الدخول.',
        icon: LucideIcons.bell,
      );
    }

    if (!suppressData && provider.isLoading && notifications.isEmpty) {
      return AarastSkeleton.list(
        rows: 6,
        rowHeight: 84,
        withHeader: false,
        padding: const EdgeInsets.fromLTRB(
          0,
          AarastV3Space.x2,
          0,
          AarastV3Space.x6,
        ),
      );
    }

    if (!suppressData &&
        provider.errorMessage != null &&
        notifications.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: _notificationsEmptyTop),
          // Critique أ4: the kit's state, as every list says it.
          JourneyListState(
            key: const ValueKey('notifications-error'),
            phase: JourneyListPhase.error,
            section: JourneySection.home,
            errorMessage: provider.errorMessage,
            onRetry: _load,
          ),
        ],
      );
    }

    if (notifications.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: _notificationsSkeletonRow),
          // Critique أ4: the kit's empty state. Nothing to do here: a quiet
          // list is good news, so no action is offered.
          JourneyListState(
            key: ValueKey('notifications-empty'),
            phase: JourneyListPhase.empty,
            section: JourneySection.home,
            emptyIcon: LucideIcons.bellOff,
            emptyTitle: AarastV3Copy.quietNotificationsTitle,
            emptyMessage: AarastV3Copy.quietNotificationsMessage,
          ),
        ],
      );
    }

    final now = (widget.clock ?? appNow)();
    // D87: an old copy is said; reads and archives queue on the phone.
    final staleNotice = <Widget>[
      if (provider.isStale) ...[
        JourneyListNotice(offline: true, keepsChanges: true, onRetry: _load),
        const SizedBox(height: AarastV3Space.x3),
      ],
    ];
    if (participant) {
      return ListView(
        padding: AarastV3Density.pageInsets,
        children: [
          ...staleNotice,
          JourneyList(
            children: [
              for (final notification in notifications)
                _NotificationRow(
                  notification: notification,
                  now: now,
                  plain: true,
                  planName: _planNameOf(notification),
                  onTap: () => _openNotification(provider, notification),
                  onArchive: () => _archive(provider, notification),
                ),
            ],
          ),
          if (provider.hasMore) ...[
            const SizedBox(height: AarastV3Space.x3),
            JourneyButton.quiet(
              label: 'عرض المزيد',
              icon: LucideIcons.chevronsDown,
              loading: provider.isLoadingMore,
              expand: true,
              onPressed: () =>
                  provider.loadMore(weddingPlanId: widget.weddingPlanId),
            ),
          ],
          const SizedBox(height: AarastV3Space.x3),
          // True: a notice goes to its own reader only, and the push copy is
          // chosen by type and marked private (push-delivery.service.ts).
          const JourneyNote(
            key: ValueKey('participant-notifications-note'),
            text: 'يصلك ما يخصك فقط، وعلى شاشة القفل تظهر بلا أسماء ولا مبالغ.',
            icon: LucideIcons.bellRing,
          ),
        ],
      );
    }

    final groups = groupNotificationsByTime(notifications, now);

    return ListView(
      padding: AarastV3Density.pageInsets,
      children: [
        ...staleNotice,
        for (final group in groups) ...[
          JourneySectionTitle(group.$1),
          JourneyBox(
            padding: EdgeInsets.zero,
            child: JourneyList(
              children: [
                for (final notification in group.$2)
                  _NotificationRow(
                    notification: notification,
                    now: now,
                    planName: _planNameOf(notification),
                    onTap: () => _openNotification(provider, notification),
                    onArchive: () => _archive(provider, notification),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AarastV3Space.x3),
        ],
        if (provider.hasMore) ...[
          const SizedBox(height: AarastV3Space.x1),
          JourneyButton.quiet(
            label: 'عرض المزيد',
            icon: LucideIcons.chevronsDown,
            loading: provider.isLoadingMore,
            expand: true,
            onPressed: () =>
                provider.loadMore(weddingPlanId: widget.weddingPlanId),
          ),
          const SizedBox(height: AarastV3Space.x3),
        ],
        // True: the push copy is chosen by type only and marked private
        // (push-delivery.service.ts), so names and amounts never show there.
        const JourneyNote(
          text: 'على شاشة القفل تظهر بلا أسماء ولا مبالغ.',
          icon: LucideIcons.lock,
        ),
      ],
    );
  }

  Future<void> _load() {
    if (_isLocalPlanNotifications) {
      if (mounted && !_suppressAccountData) {
        setState(() {
          _isCheckingAccount = false;
          _showLoginGate = false;
          _suppressAccountData = true;
        });
      }
      return Future<void>.value();
    }
    return _loadAccountNotifications();
  }

  Future<void> _loadAccountNotifications() async {
    setState(() {
      _isCheckingAccount = true;
      _showLoginGate = false;
    });

    final shouldGate = await AuthActionGuard.shouldGateAccountOnly(context);
    if (!mounted) return;

    setState(() {
      _isCheckingAccount = false;
      _showLoginGate = shouldGate;
    });

    if (shouldGate) return;

    if (AppFeatureFlags.devBypassLoginGatesForUxExploration &&
        !await AuthActionGuard.hasAccount(context)) {
      if (mounted && !_suppressAccountData) {
        setState(() => _suppressAccountData = true);
      }
      return;
    }
    if (!mounted) return;
    if (_suppressAccountData) {
      setState(() => _suppressAccountData = false);
    }
    final provider = context.read<NotificationsProvider>();
    // The pushed notice is asked for beside the list, by its id.
    final requested = _lookUpRequestedNotification(provider);
    await provider.loadNotifications(weddingPlanId: widget.weddingPlanId);
    if (requested != null) {
      await _openRequestedNotification(provider, requested);
    }
  }

  bool _requestedNotificationOpened = false;

  /// Once per screen: a refresh of the list does not open it again.
  Future<NoticeLookup>? _lookUpRequestedNotification(
    NotificationsProvider provider,
  ) {
    final id = widget.openNotificationId;
    if (id == null || _requestedNotificationOpened) return null;
    _requestedNotificationOpened = true;
    provider.markOpened(id);
    return provider.lookUpNotice(id);
  }

  Future<void> _openRequestedNotification(
    NotificationsProvider provider,
    Future<NoticeLookup> requested,
  ) async {
    var lookup = await requested;
    if (lookup.outcome == NoticeLookupOutcome.unreachable) {
      // Asked beside the list: the list read since may hold its copy.
      final copy = await provider.listedNotice(widget.openNotificationId!);
      if (copy != null) {
        lookup = (outcome: NoticeLookupOutcome.found, notice: copy);
      }
    }
    if (!mounted) return;
    switch (lookup.outcome) {
      case NoticeLookupOutcome.found:
        await _openNotification(provider, lookup.notice!);
      case NoticeLookupOutcome.gone:
        AarastToast.showInfo(context, noticeGoneLine);
      case NoticeLookupOutcome.unreachable:
        AarastToast.showInfo(context, noticeUnreachableLine(context));
    }
  }

  Future<void> _markAllRead(NotificationsProvider provider) async {
    final marked = await provider.markAllRead(
      weddingPlanId: widget.weddingPlanId,
    );
    if (!mounted) return;
    if (marked) {
      AarastToast.showSuccess(context, 'قُرئت كل الإشعارات.');
    } else {
      AarastToast.showError(
        context,
        provider.errorMessage ?? 'لم نتمكن من تعليم كل الإشعارات مقروءة.',
      );
    }
  }

  Future<void> _openNotification(
    NotificationsProvider provider,
    AarastNotification notification,
  ) async {
    final target = resolveNotificationRouteTarget(notification);
    if (target == null || !isSafeNotificationRouteTarget(target)) return;
    // RA-MO-150: a second tap while one opens sends nothing.
    if (_opening) return;
    _opening = true;
    // Being marked read is secondary: a failure (offline) still opens what
    // the notification points to, and it stays unread to be marked later.
    if (!_isNotificationTargetCompatible(target)) {
      try {
        await _openInItsPlan(provider, notification, target);
      } finally {
        _opening = false;
      }
      return;
    }
    // RA-MO-150: the page opens at once; being marked read (two trips to
    // the server) no longer holds it.
    unawaited(provider.markRead(notification));
    if (isPlanShellNotificationRouteTarget(target)) {
      // This screen gives way to the plan's tab: it stays held until that
      // is drawn, so a tap on the list before it goes opens nothing more.
      context.go(target);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _opening = false;
      });
      return;
    }
    try {
      // Held until the page opened is closed, for the same reason.
      await context.push(target);
    } finally {
      _opening = false;
    }
  }

  /// A notification is opening (RA-MO-150).
  bool _opening = false;

  /// A notice for another of the account's plans (the groom's second plan,
  /// or one he helps in): that plan opens first, then the notice's page, as
  /// choosing the plan by hand does. A plan no longer reachable says so.
  Future<void> _openInItsPlan(
    NotificationsProvider provider,
    AarastNotification notification,
    String target,
  ) async {
    final planId = _targetPlanId(target);
    final controller = context.read<AccountContextController?>();
    // D112 (Q-21): the reminders of a plan in the memories keep coming
    // (its payment dates and loan repayments), and its owner reads it. The
    // notice said «خطة ما عاد توصل لها» and stayed unread for good.
    final path = planId == null || _isLocalPlanNotifications
        ? null
        : controller?.contexts
              .where(
                (path) =>
                    path.isPlan && path.opens && path.weddingPlanId == planId,
              )
              .firstOrNull;
    if (controller == null || path == null) {
      AarastToast.showError(
        context,
        'هذا الإشعار لخطة لم يعد هذا الحساب يصل إليها.',
      );
      return;
    }
    // Read before the switch: switching plans starts the session afresh.
    await provider.markRead(notification);
    if (!mounted) return;
    final router = GoRouter.of(context);
    // A memory opens as the server lists it, to be read; it is never made
    // the active plan.
    final switched = path.isOwnerMemory
        ? await controller.openReadOnlyContext(path.contextKey)
        : await controller.select(path.contextKey);
    if (!switched || controller.selectedContext?.weddingPlanId != planId) {
      if (mounted) {
        AarastToast.showError(
          context,
          controller.errorMessage ??
              context.say(
                'لم نتمكن من فتح الخطة. أعد المحاولة.',
                'لم نتمكن من فتح الخطة. أعيدي المحاولة.',
              ),
        );
      }
      return;
    }
    // A memory's reminders point to pages that are read (the agreement, the
    // loans); the server sends it no other kind after archiving.
    router.go(target);
    // RA-MO-151: the app moved to another plan; it says which.
    final name = path.displayName.trim();
    if (mounted && name.isNotEmpty) {
      AarastToast.showInfo(context, 'فتحنا «$name»');
    }
  }

  /// RA-MO-151: the account's list mixed two plans' notices with no word of
  /// whose; each says its plan once the account has more than one.
  String? _planNameOf(AarastNotification notification) {
    if (widget.weddingPlanId != null) return null;
    final planId = notification.weddingPlanId;
    if (planId == null) return null;
    final plans = [
      for (final path
          in context.read<AccountContextController?>()?.contexts ?? const [])
        if (path.isPlan) path,
    ];
    if (plans.map((path) => path.weddingPlanId).toSet().length < 2) {
      return null;
    }
    final name = plans
        .where((path) => path.weddingPlanId == planId)
        .firstOrNull
        ?.displayName
        .trim();
    return name == null || name.isEmpty ? null : name;
  }

  String? _targetPlanId(String target) {
    final segments = Uri.tryParse(target)?.pathSegments;
    return segments != null &&
            segments.length >= 2 &&
            segments.first == 'wedding-plans'
        ? segments[1]
        : null;
  }

  Future<void> _archive(
    NotificationsProvider provider,
    AarastNotification notification,
  ) async {
    final archived = await provider.archiveNotification(notification);
    if (archived || !mounted) return;
    AarastToast.showError(
      context,
      provider.errorMessage ?? 'لم نتمكن من حذف الإشعار',
    );
  }

  bool _isNotificationTargetCompatible(String target) {
    final targetPlanId = _targetPlanId(target);
    if (targetPlanId == null) return true;
    if (_isLocalPlanNotifications) {
      return targetPlanId == widget.weddingPlanId;
    }
    final selected = context.read<AccountContextController?>()?.selectedContext;
    return selected?.isPlan == true && selected?.weddingPlanId == targetPlanId;
  }
}

/// «اليوم», «هذا الأسبوع» and «أقدم»: a notification keeps its place when
/// it is read.
@visibleForTesting
List<(String, List<AarastNotification>)> groupNotificationsByTime(
  List<AarastNotification> notifications,
  DateTime now,
) {
  final today = DateUtils.dateOnly(now);
  final weekStart = addPlanDays(today, -6);
  final todays = <AarastNotification>[];
  final week = <AarastNotification>[];
  final older = <AarastNotification>[];
  for (final notification in notifications) {
    final day = DateUtils.dateOnly(notification.createdAt.toLocal());
    if (!day.isBefore(today)) {
      todays.add(notification);
    } else if (!day.isBefore(weekStart)) {
      week.add(notification);
    } else {
      older.add(notification);
    }
  }
  return [
    if (todays.isNotEmpty) ('اليوم', todays),
    if (week.isNotEmpty) ('هذا الأسبوع', week),
    if (older.isNotEmpty) ('أقدم', older),
  ];
}

/// «قبل ساعة», «قبل 3 ساعات», then the weekday, then the date.
@visibleForTesting
String notificationWhenLabel(DateTime at, DateTime now) {
  final local = at.toLocal();
  final minutes = now.difference(local).inMinutes;
  if (minutes < 1) return 'الآن';
  if (minutes < 60) {
    return 'قبل ${arabicCount(minutes, one: 'دقيقة', two: 'دقيقتين', few: 'دقائق', many: 'دقيقة')}';
  }
  if (DateUtils.isSameDay(local, now)) {
    final hours = now.difference(local).inHours;
    return 'قبل ${arabicCount(hours, one: 'ساعة', two: 'ساعتين', few: 'ساعات', many: 'ساعة')}';
  }
  // By the calendar, as the groups above count: last Friday's evening is
  // under seven times 24 hours old on a Friday afternoon, and «الجمعة»
  // then read as today.
  final days = DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime.utc(local.year, local.month, local.day)).inDays;
  if (days <= 6) return formatArabicWeekday(local);
  return formatArabicCompactDate(local);
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({
    required this.notification,
    required this.onTap,
    required this.onArchive,
    required this.now,
    this.plain = false,
    this.planName,
  });

  final AarastNotification notification;

  /// RA-MO-151: whose plan it is, in an account list of several plans.
  final String? planName;
  final DateTime now;
  final VoidCallback onTap;
  final VoidCallback onArchive;

  /// q21: the title, the line and a teal dot when new; no time and no
  /// archive button (archiving stays a screen-reader action).
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final tone = _tone(notification.type, context.accent);
    final hideAmounts = context.select<FinanceProvider?, bool>(
      (finance) => finance?.amountsHidden ?? false,
    );
    final copy = (
      title: notification.title,
      body: notificationLine(notification, hideAmounts: hideAmounts),
    );
    final urgent = notification.priority.toUpperCase() == 'URGENT';
    final when = notificationWhenLabel(notification.createdAt, now);
    // RA-MO-27: one node for the whole notice, read with its words; the
    // archive stays as its custom action.
    return Semantics(
      container: true,
      excludeSemantics: true,
      button: true,
      label: [
        if (notification.isUnread) 'جديد',
        if (urgent) 'عاجل',
        ?planName,
        copy.title,
        copy.body,
        when,
      ].join('، '),
      onTap: onTap,
      customSemanticsActions: {
        const CustomSemanticsAction(label: 'أرشفة الإشعار'): onArchive,
      },
      // Critique ت3: a swipe archives it, as a task or a payment is finished,
      // instead of a small archive icon on every row. The row leaves when
      // the archive is done (the list drops it); a failed one stays, and
      // says why.
      child: plain
          ? _body(context, tone, copy, urgent, when)
          : Dismissible(
              key: ValueKey('notification-swipe-${notification.id}'),
              direction: DismissDirection.endToStart,
              confirmDismiss: (_) async {
                onArchive();
                return false;
              },
              background: Container(
                alignment: AlignmentDirectional.centerEnd,
                padding: const EdgeInsetsDirectional.only(
                  end: AarastV3Space.x5,
                ),
                decoration: BoxDecoration(
                  color: AarastV3Color.paperQuiet,
                  borderRadius: BorderRadius.circular(AarastV3Radius.card),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.archive,
                      size: AarastV3Icon.md,
                      color: AarastV3Color.textMuted,
                    ),
                    SizedBox(width: AarastV3Space.x1),
                    Text('أرشفة'),
                  ],
                ),
              ),
              child: _body(context, tone, copy, urgent, when),
            ),
    );
  }

  Widget _body(
    BuildContext context,
    _NotificationTone tone,
    ({String title, String body}) copy,
    bool urgent,
    String when,
  ) {
    return AarastPressable(
      key: ValueKey('notification-${notification.id}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AarastV3Space.x4,
          AarastV3Space.x3,
          AarastV3Space.x2,
          AarastV3Space.x3,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            JourneyIconTile(
              icon: tone.icon,
              color: tone.color,
              soft: tone.soft,
            ),
            const SizedBox(width: AarastV3Space.x3),
            Expanded(
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (planName case final name?)
                      Text(
                        name,
                        key: const ValueKey('notification-plan'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: JourneyType.of(
                          JourneyType.caption,
                          weight: JourneyType.bold,
                          color: context.accent.primary,
                        ),
                      ),
                    Text(
                      copy.title,
                      style: JourneyType.of(
                        JourneyType.lead,
                        // Critique ت1: a read notice is at the regular
                        // weight, so read and unread differ beyond a dot.
                        weight: notification.isUnread
                            ? JourneyType.bold
                            : FontWeight.w400,
                        color: urgent
                            ? AarastV3Color.danger
                            : AarastV3Color.ink,
                      ),
                    ),
                    if (copy.body.trim().isNotEmpty)
                      Text(
                        copy.body,
                        style: JourneyType.of(
                          JourneyType.small,
                          color: AarastV3Color.textMuted,
                        ),
                      ),
                    if (!plain)
                      Text(
                        when,
                        style: JourneyType.of(
                          JourneyType.caption,
                          color: AarastV3Color.textFaint,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (plain)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  top: AarastV3Space.x1,
                  end: AarastV3Space.x2,
                ),
                child: SizedBox.square(
                  dimension: AarastV3Space.x2,
                  child: notification.isUnread
                      ? DecoratedBox(
                          key: const ValueKey('notification-unread-dot'),
                          decoration: BoxDecoration(
                            color: context.accent.primary,
                            shape: BoxShape.circle,
                          ),
                        )
                      : null,
                ),
              )
            else
              // Archiving is the row's swipe (critique ت3).
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  top: AarastV3Space.x1,
                  end: AarastV3Space.x2,
                ),
                child: SizedBox.square(
                  dimension: AarastV3Space.x2,
                  // Critique ت2: unread is not danger; the plan's colour.
                  child: notification.isUnread
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            color: context.accent.primary,
                            shape: BoxShape.circle,
                          ),
                        )
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NotificationTone {
  const _NotificationTone({
    required this.icon,
    required this.color,
    required this.soft,
  });

  final IconData icon;
  final Color color;
  final Color soft;
}

/// Each notification takes its section's colour: providers cobalt, tasks
/// and payments saffron, guests lilac, danger for what is late or over.
_NotificationTone _tone(String type, JourneyAccent accent) {
  final t = type.toUpperCase();
  if (t.contains('OVERDUE') || t.contains('EXCEEDED')) {
    return const _NotificationTone(
      icon: LucideIcons.alertTriangle,
      color: AarastV3Color.danger,
      soft: AarastV3Color.dangerSoft,
    );
  }
  if (t.contains('QUOTE')) {
    return _NotificationTone(
      icon: LucideIcons.mailOpen,
      color: accent.primary,
      soft: accent.primarySoft,
    );
  }
  if (t == 'BOOKING_UPDATED') {
    return const _NotificationTone(
      icon: LucideIcons.calendarCheck,
      color: AarastV3Color.mint,
      soft: AarastV3Color.mintSoft,
    );
  }
  if (t.contains('PAYMENT_SCHEDULE') || t.contains('LOAN_REPAYMENT')) {
    return const _NotificationTone(
      icon: LucideIcons.calendarClock,
      color: AarastV3Color.brandAccentStrong,
      soft: AarastV3Color.brandAccentSoft,
    );
  }
  if (t == 'GUEST_RESPONDED') {
    return _NotificationTone(
      icon: LucideIcons.userCheck,
      color: accent.primary,
      soft: accent.primarySoft,
    );
  }
  if (t.contains('TASK')) {
    return const _NotificationTone(
      icon: LucideIcons.listChecks,
      color: AarastV3Color.brandAccentStrong,
      soft: AarastV3Color.brandAccentSoft,
    );
  }
  if (t.contains('SHARING')) {
    return _NotificationTone(
      icon: LucideIcons.userPlus,
      color: accent.primary,
      soft: accent.primarySoft,
    );
  }
  return _NotificationTone(
    icon: LucideIcons.heart,
    color: accent.primary,
    soft: accent.primarySoft,
  );
}
