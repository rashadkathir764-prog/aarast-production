import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/security/screen_protection.dart';
import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/widgets/aarast_ui.dart'
    show AarastInlineSpinner, AarastScreenFrame;
import '../../auth/auth_api.dart'
    show AuthActionGuard, AuthController, AuthStatus;
import '../models/account_context.dart';
import '../providers/account_context_controller.dart';

enum WeddingPlanRouteAccess {
  viewPlan,
  ownerDashboard,
  viewMoney,
  manageMoney,

  /// Paying what was already agreed: a payment on an agreement, a date
  /// paid. Who manages the money, and the owner of a plan in the memories
  /// (D112, Q-21).
  settleMoney,

  /// RA-MO-180: the owner's own money picture, where the money comes from
  /// (and the mahr's moment). The server shows it to the owner alone, even
  /// to a member with money rights; reading it.
  ownerMoney,

  /// RA-MO-180: recording the mahr, the owner's alone on the server.
  ownerManageMoney,
  manageTasks,
  manageGuests,
  manageProviders,
  inviteMembers,
  unknown,
}

class WeddingPlanContextGate extends StatelessWidget {
  const WeddingPlanContextGate({
    required this.weddingPlanId,
    required this.child,
    this.requiredAccess = WeddingPlanRouteAccess.viewPlan,
    super.key,
  });

  final String weddingPlanId;
  final Widget child;
  final WeddingPlanRouteAccess requiredAccess;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AccountContextController?>();
    final auth = context.watch<AuthController?>();
    if (auth != null && auth.status == AuthStatus.checking) {
      return const _GateLoading();
    }
    if (auth != null && auth.status == AuthStatus.unauthenticated) {
      if (AuthActionGuard.isLocalGuestPlanId(weddingPlanId)) {
        return child;
      }
      return _LoginRequiredPlanContext(planId: weddingPlanId);
    }
    if (controller == null) {
      _logBlockedRoute(null, weddingPlanId, 'context_controller_missing');
      return const _MismatchedPlanContext();
    }
    if (!controller.isRefreshing && controller.errorMessage != null) {
      return _MismatchedPlanContext(
        title: 'لم نتمكن من التحقق من الخطة',
        message: controller.errorMessage!,
      );
    }
    if (!controller.hasLoadedContexts) {
      return const _GateLoading();
    }
    // While the contexts are read again (each return to the app, each pull
    // to refresh) the page stays as it is, on the right last confirmed.
    // D112 (Q-17): the page closes only when the server answers that the
    // right was withdrawn, not while it is being asked; without a
    // connection that question takes the whole timeout. Drawing a spinner
    // in the page's place also tore it down with whatever was being typed
    // in it (RA-MO-135).
    if (isWeddingPlanRouteCompatible(
      controller,
      weddingPlanId,
      requiredAccess: requiredAccess,
    )) {
      return ContextGateHeldPage(
        covered: false,
        cover: const _GateLoading(),
        // D112 (Q-8): every money page passes this gate by a money access,
        // so this is where it is protected from a screenshot while the
        // account's lock is on. Always in the tree, so a page keeps its
        // state when the access asked of the same route changes.
        child: MoneyScreenShield(
          active: switch (requiredAccess) {
            WeddingPlanRouteAccess.viewMoney ||
            WeddingPlanRouteAccess.manageMoney ||
            WeddingPlanRouteAccess.settleMoney ||
            WeddingPlanRouteAccess.ownerMoney ||
            WeddingPlanRouteAccess.ownerManageMoney => true,
            _ => false,
          },
          child: child,
        ),
      );
    }
    if (controller.isRefreshing) {
      return const _GateLoading();
    }

    final selected = controller.selectedContext;
    final samePlan =
        selected?.isPlan == true && selected?.weddingPlanId == weddingPlanId;
    _logBlockedRoute(
      selected?.contextKey,
      weddingPlanId,
      samePlan
          ? 'selected_context_permission_denied'
          : 'selected_context_mismatch',
    );
    // RA-MO-339: a plan he was taken off is named by its owner's word, as
    // P9 does. p17: «العروسة شالتك من خطتها» read as a blame; the line says
    // where he stands and that his work is kept.
    final removed = samePlan
        ? null
        : controller.removedPlanPath(weddingPlanId)?.planOwnerWord;
    if (removed != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => controller.removedPlanPathShown(weddingPlanId),
      );
    }
    final closed = samePlan ? _closedSection(selected!, requiredAccess) : null;
    return _MismatchedPlanContext(
      title: samePlan
          ? (closed == null ? 'هذا القسم غير مفتوح لك' : closed.title)
          : 'هذه الخطة لم تعد لك',
      message: samePlan
          ? (closed?.message ?? 'صلاحيتك في هذه الخطة لا تفتح هذا القسم.')
          : removed == null
          ? null
          : context.say(
              'لم تعد مشاركًا في خطة $removed، وما سجّلته محفوظ باسمك. '
                  'عد إلى الرئيسية واختر خطة أخرى.',
              'لم تعودي مشاركة في خطة $removed، وما سجّلتِه محفوظ باسمك. '
                  'عودي إلى الرئيسية واختاري خطة أخرى.',
            ),
    );
  }
}

/// p15: a section a participant's rights do not open, named with who opens
/// it and where, as the participant's lock tabs say it («المال عند العريس.
/// يفتحه لك من «المشاركين».»). Null where no owner can open it for them: the
/// owner's own pages, and an owner reading a memory.
({String title, String message})? _closedSection(
  AccountContext selected,
  WeddingPlanRouteAccess access,
) {
  if (selected.role != AccountContextRole.contributor) return null;
  final section = switch (access) {
    WeddingPlanRouteAccess.viewMoney => 'المال',
    WeddingPlanRouteAccess.manageMoney ||
    WeddingPlanRouteAccess.settleMoney => 'التسجيل في المال',
    WeddingPlanRouteAccess.manageTasks => 'تعديل المهام',
    WeddingPlanRouteAccess.manageGuests => 'تعديل الضيوف',
    WeddingPlanRouteAccess.manageProviders => 'تعديل المزوّدين',
    WeddingPlanRouteAccess.inviteMembers => 'دعوة المشاركين',
    _ => null,
  };
  if (section == null) return null;
  final owner = selected.planOwnerWord;
  final opens = selected.persona == AccountContextPersona.bride
      ? 'تفتحه'
      : 'يفتحه';
  return (
    title: '$section غير مفتوح لك',
    message: '$section عند $owner. $opens لك من «المشاركين».',
  );
}

/// A page the gates keep alive while they cannot show it: [child] stays in
/// the tree with its state, unpainted, untouchable and silent to the screen
/// reader, under [cover], for as long as [covered]. Both gates always put
/// their page here, covered or not, so it is the same element either way.
class ContextGateHeldPage extends StatelessWidget {
  const ContextGateHeldPage({
    required this.covered,
    required this.cover,
    required this.child,
    super.key,
  });

  final bool covered;
  final Widget cover;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Offstage(
          offstage: covered,
          child: TickerMode(enabled: !covered, child: child),
        ),
        if (covered) cover,
      ],
    );
  }
}

bool isWeddingPlanRouteCompatible(
  AccountContextController controller,
  String routeWeddingPlanId, {
  WeddingPlanRouteAccess requiredAccess = WeddingPlanRouteAccess.viewPlan,
}) {
  final selected = controller.selectedContext;
  return selected?.isPlan == true &&
      selected?.weddingPlanId == routeWeddingPlanId &&
      selected != null &&
      accountContextAllowsPlanAccess(selected, requiredAccess);
}

bool accountContextAllowsPlanAccess(
  AccountContext selected,
  WeddingPlanRouteAccess requiredAccess,
) {
  // D112 (Q-21): the owner's plan in the memories opens to read. Its write
  // rights are all false (the server's word), so every route that changes
  // the plan stays shut by the lines below.
  if (!selected.opens ||
      !selected.isPlan ||
      !selected.permissions.canViewPlan) {
    return false;
  }
  final permissions = selected.permissions;
  return switch (requiredAccess) {
    WeddingPlanRouteAccess.viewPlan => true,
    // The owner's own home offers what a memory no longer takes; a memory
    // is read through the reading pages.
    WeddingPlanRouteAccess.ownerDashboard =>
      selected.role == AccountContextRole.owner && selected.isAvailable,
    WeddingPlanRouteAccess.viewMoney => permissions.canViewMoney,
    WeddingPlanRouteAccess.manageMoney => permissions.canManageMoney,
    // The server accepts a payment of what was agreed on an archived plan
    // from who manages its money by role (G15); the owner always does.
    WeddingPlanRouteAccess.settleMoney =>
      permissions.canManageMoney || selected.isOwnerMemory,
    WeddingPlanRouteAccess.ownerMoney =>
      selected.role == AccountContextRole.owner && permissions.canViewMoney,
    WeddingPlanRouteAccess.ownerManageMoney =>
      selected.role == AccountContextRole.owner && permissions.canManageMoney,
    WeddingPlanRouteAccess.manageTasks => permissions.canManageTasks,
    WeddingPlanRouteAccess.manageGuests => permissions.canManageGuests,
    WeddingPlanRouteAccess.manageProviders => permissions.canManageProviders,
    WeddingPlanRouteAccess.inviteMembers => permissions.canInviteMembers,
    WeddingPlanRouteAccess.unknown => false,
  };
}

class SelectedWeddingPlanContextGate extends StatelessWidget {
  const SelectedWeddingPlanContextGate({
    required this.child,
    this.requiredAccess = WeddingPlanRouteAccess.viewPlan,
    super.key,
  });

  final Widget child;
  final WeddingPlanRouteAccess requiredAccess;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController?>();
    if (auth != null && auth.status == AuthStatus.checking) {
      return const _GateLoading();
    }
    if (auth != null && auth.status == AuthStatus.unauthenticated) {
      return child;
    }

    final controller = context.watch<AccountContextController?>();
    if (controller == null) {
      appLogEvent(
        'ROUTE_BLOCKED',
        category: AppLogCategory.navigation,
        targetRoute: '/wedding-plans/:selected',
        reason: 'context_controller_missing',
        source: 'SelectedWeddingPlanContextGate',
      );
      return const _MismatchedPlanContext();
    }
    if (!controller.isRefreshing && controller.errorMessage != null) {
      return _MismatchedPlanContext(
        title: 'لم نتمكن من التحقق من الخطة',
        message: controller.errorMessage!,
      );
    }
    if (!controller.hasLoadedContexts) {
      return const _GateLoading();
    }
    // As above: the open page stays while the contexts are read again.
    final selected = controller.selectedContext;
    if (selected != null &&
        accountContextAllowsPlanAccess(selected, requiredAccess)) {
      return ContextGateHeldPage(
        covered: false,
        cover: const _GateLoading(),
        child: child,
      );
    }
    if (controller.isRefreshing) {
      return const _GateLoading();
    }
    appLogEvent(
      'ROUTE_BLOCKED',
      category: AppLogCategory.navigation,
      activeContextKey: selected?.contextKey,
      targetRoute: '/wedding-plans/:selected',
      reason: selected?.isPlan == true
          ? 'selected_context_permission_denied'
          : 'selected_context_is_not_plan',
      source: 'SelectedWeddingPlanContextGate',
    );
    return const _MismatchedPlanContext();
  }
}

void _logBlockedRoute(String? contextKey, String weddingPlanId, String reason) {
  appLogEvent(
    'ROUTE_BLOCKED',
    category: AppLogCategory.navigation,
    activeContextKey: contextKey,
    targetRoute: '/wedding-plans/$weddingPlanId',
    reason: reason,
    source: 'WeddingPlanContextGate',
  );
}

class _LoginRequiredPlanContext extends StatelessWidget {
  const _LoginRequiredPlanContext({required this.planId});

  final String planId;

  @override
  Widget build(BuildContext context) {
    return _GatePage(
      child: JourneyListState(
        key: const ValueKey('wedding-plan-context-login'),
        phase: JourneyListPhase.empty,
        section: JourneySection.home,
        emptyIcon: LucideIcons.lock,
        emptyTitle: context.say('ادخل أولًا', 'ادخلي أولًا'),
        emptyMessage: context.say(
          'ادخل بحسابك لنفتح لك هذه الخطة.',
          'ادخلي بحسابك لنفتح لك هذه الخطة.',
        ),
        emptyAction: 'تسجيل الدخول',
        onEmptyAction: () {
          final resume = AppRouter.weddingPlanDashboard(planId);
          context.go(
            Uri(
              path: AppRouter.login,
              queryParameters: {'resume': resume},
            ).toString(),
          );
        },
      ),
    );
  }
}

class _MismatchedPlanContext extends StatelessWidget {
  const _MismatchedPlanContext({
    this.title = 'هذه الخطة لم تعد لك',
    this.message,
  });

  final String title;

  /// Null says the plan is no longer the reader's, in the reader's own form.
  final String? message;

  @override
  Widget build(BuildContext context) {
    return _GatePage(
      child: JourneyListState(
        key: const ValueKey('wedding-plan-context-mismatch'),
        phase: JourneyListPhase.empty,
        section: JourneySection.home,
        emptyIcon: LucideIcons.shieldAlert,
        emptyTitle: title,
        emptyMessage:
            message ??
            context.say(
              'لم تعد ضمن خططك. عد إلى الرئيسية واختر خطة أخرى.',
              'لم تعد ضمن خططك. عودي إلى الرئيسية واختاري خطة أخرى.',
            ),
        // The page says «ارجع للرئيسية» and has no bar of its own; without
        // this a person who opened a stale link stays shut in.
        emptyAction: 'الرئيسية',
        onEmptyAction: () => context.go(AppRouter.home),
      ),
    );
  }
}

/// The gate's own page: the canvas and the kit's padding.
class _GatePage extends StatelessWidget {
  const _GatePage({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AarastScreenFrame(
      backgroundColor: AarastV3Color.canvas,
      child: ListView(padding: AarastV3Density.pageInsets, children: [child]),
    );
  }
}

/// While the plan is checked: the kit's spinner on the canvas.
class _GateLoading extends StatelessWidget {
  const _GateLoading();

  @override
  Widget build(BuildContext context) {
    return const AarastScreenFrame(
      backgroundColor: AarastV3Color.canvas,
      child: Center(
        child: AarastInlineSpinner(
          key: ValueKey('wedding-plan-context-loading'),
          dimension: AarastV3Icon.xl,
          color: AarastV3Color.primary,
        ),
      ),
    );
  }
}
