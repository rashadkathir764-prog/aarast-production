part of 'app_router.dart';

// Account-level screens: notifications, invites, more, settings, support, plans.
List<RouteBase> _accountRoutes() => [
  GoRoute(
    path: AppRouter.notifications,
    builder: (context, state) => NotificationsScreen(
      openNotificationId:
          state.uri.queryParameters[AppRouter.openNotificationParameter],
    ),
  ),
  // x04 «تساعد في عرس أحد؟»: the way in for a participant without the link
  // open yet; the link itself opens the invite (q01 to q03).
  GoRoute(
    path: AppRouter.inviteAccess,
    builder: (context, state) => const FromFamilyScreen(),
  ),
  GoRoute(
    path: '/invites/:token',
    builder: (context, state) =>
        InviteDecisionScreen(token: state.pathParameters['token'] ?? ''),
  ),
  GoRoute(
    path: AppRouter.more,
    builder: (context, state) => const MoreScreen(),
  ),
  GoRoute(
    path: AppRouter.settings,
    builder: (context, state) => const SettingsScreen(),
  ),
  GoRoute(
    path: AppRouter.lockSettings,
    builder: (context, state) => const LockSettingsScreen(),
  ),
  // w40 «الخصوصية» and w05 «حذف الحساب» (D63); w06 shows over everything
  // while the account waits (the gate in app.dart).
  GoRoute(
    path: AppRouter.privacy,
    builder: (context, state) => const PrivacyScreen(),
  ),
  // D84 «فحص الاتصال»: open to everyone, account or not.
  GoRoute(
    path: AppRouter.connectionCheck,
    builder: (context, state) => const ConnectionCheckScreen(),
  ),
  GoRoute(
    path: AppRouter.deleteAccount,
    builder: (context, state) => const DeleteAccountScreen(),
  ),
  GoRoute(
    path: AppRouter.support,
    builder: (context, state) {
      final returnLocation = AppRouter.supportReturnLocation(state.uri);
      final selected = context
          .watch<AccountContextController?>()
          ?.selectedContext;
      final fromApplication = returnLocation == AppRouter.providerApply;
      return SupportScreen(
        returnLocation: returnLocation,
        isProvider:
            fromApplication ||
            returnLocation == AppRouter.providerDashboard ||
            returnLocation == AppRouter.providerSettings ||
            selected?.isProvider == true,
        isParticipant: selected?.role == AccountContextRole.contributor,
        canUseProviderOperations:
            !fromApplication &&
            selected?.capabilities.canUseProviderOperations == true,
      );
    },
  ),
  GoRoute(
    path: AppRouter.weddingPlans,
    builder: (context, state) => const MyWeddingPlansScreen(),
  ),
  // w11 «خطة جديدة»: another plan is made with the designed steps (a02b
  // to a08), not a separate form.
  GoRoute(
    path: AppRouter.createWeddingPlan,
    builder: (context, state) => const SmartWelcomeScreen(newPlan: true),
  ),
];
