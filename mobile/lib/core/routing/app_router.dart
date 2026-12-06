import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import 'plan_shell_router.dart';
import '../experience_v3/aarast_journey_profile.dart'
    show JourneyProfile, JourneyProfileScope;
import '../diagnostics/app_logger.dart';
import '../../features/account_contexts/account_contexts_api.dart'
    show
        AccountContextController,
        AccountContextRole,
        SelectedWeddingPlanContextGate,
        WeddingPlanContextGate,
        WeddingPlanRouteAccess;
import '../../features/auth/auth_api.dart'
    show
        LoginScreen,
        OtpScreen,
        OtpScreenArgs,
        ProviderRegisterScreen,
        RegisterScreen,
        ResetPasswordScreen,
        SplashScreen;
import '../../features/chat/chat_api.dart'
    show ChatScreen, ConversationListView, QuoteConversationEntryScreen;
import '../../features/finance/finance_api.dart'
    show
        BudgetCategory,
        BudgetCategoryDetailsScreen,
        BudgetCategoryFormScreen,
        CostDetailsScreen,
        CostDraftIntent,
        CostFormScreen,
        CostPaymentDetailsScreen,
        FinanceProvider,
        FundingSourcesScreen,
        MoneyBudgetScreen,
        PayerPaymentsScreen,
        MoneyOverviewScreen,
        MoneyReceiptsScreen,
        PayPaymentScheduleScreen,
        RecordCostPaymentScreen,
        WeddingCost;
import '../../features/guests/guests_api.dart'
    show
        GuestAttendanceScreen,
        GuestDetailsScreen,
        GuestImportScreen,
        GuestImportSource,
        GuestInviteScreen,
        GuestListScreen,
        GuestSendScreen;
import '../../features/home/home_api.dart' show DashboardEntryScreen;
import '../../features/marketplace/marketplace_api.dart'
    show
        BookingMomentScreen,
        FavoriteProvidersScreen,
        PlanBookingsScreen,
        ProviderAuthGate,
        ProviderBudgetMatchIntent,
        ProviderDetailsScreen,
        ProviderMarketplaceScreen,
        ProviderQuoteInitialContext,
        ProviderRequestsScreen,
        ProviderReviewsScreen,
        QuoteRequestScreen,
        providerRespondsLine;
import '../../features/more/more_api.dart' show MoreScreen;
import '../../features/notifications/notifications_api.dart'
    show NotificationsScreen;
import '../../features/provider_portal/provider_portal_api.dart'
    show
        AddProviderPackageScreen,
        AddProviderServiceScreen,
        EditProviderProfileScreen,
        ProviderApplyScreen,
        ProviderGalleryScreen,
        ProviderLedgerScreen,
        ProviderNotificationsScreen,
        ProviderOfferScreen,
        ProviderPerformanceScreen,
        ProviderPortalScreen,
        ProviderRequestScreen,
        ProviderReviewScreen,
        ProviderServicesScreen,
        ProviderSettingsScreen,
        ProviderShareScreen,
        providerChatCase;
import '../../features/settings/settings_api.dart'
    show
        ConnectionCheckScreen,
        DeleteAccountScreen,
        LockSettingsScreen,
        PrivacyScreen,
        SettingsScreen;
import '../../features/sharing/sharing_api.dart'
    show
        ContributionHistoryScreen,
        EditSharedMemberScreen,
        FromFamilyScreen,
        InviteDecisionScreen,
        ParticipantPlanStateScreen,
        SharedMember,
        SharingScreen;
import '../../features/shell/shell_api.dart'
    show WeddingPlanShell, participantPlanTab;
import '../../features/support/support_api.dart' show SupportScreen;
import '../../features/tasks/tasks_api.dart'
    show CreateTaskScreen, TaskDetailsScreen, TaskTimelineScreen, WeddingTask;
import '../../features/wedding_day/wedding_day_api.dart' show PlanEventsScreen;
import '../../features/wedding_plans/wedding_plans_api.dart'
    show
        MahrMomentScreen,
        MahrScreen,
        MyWeddingPlansScreen,
        PlanAssistantScreen,
        PlanCenterScreen,
        WeddingPlanDashboardScreen,
        WeddingWeekScreen;
import '../../features/welcome_gateway/welcome_gateway_api.dart'
    show SmartWelcomeScreen;
import '../config/app_feature_flags.dart';
import '../experience_v3/aarast_v3_foundations.dart';
import '../experience_v3/aarast_journey.dart';

part 'app_router.entry.dart';
part 'app_router.marketplace.dart';
part 'app_router.provider_portal.dart';
part 'app_router.conversations.dart';
part 'app_router.account.dart';
part 'app_router.plan_shell.dart';
part 'app_router.wedding_plans.dart';

enum ProviderMarketplaceLaunchOrigin { ownerMainShellProviders }

@immutable
class ProviderMarketplaceRouteResult {
  const ProviderMarketplaceRouteResult.focusQuote(this.quoteId);

  final String quoteId;
}

class AppRouter {
  const AppRouter._();

  static const splash = '/';
  static const welcome = '/welcome';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const register = '/register';
  static const resetPassword = '/reset-password';
  static const otp = '/otp';
  static const home = '/home';
  static const weddingPlans = '/wedding-plans';
  static const createWeddingPlan = '/wedding-plans/create';
  static const providerMarketplace = '/providers';
  static const favoriteProviders = '/providers/favorites';
  static const conversations = '/conversations';
  static const providerApply = '/provider/apply';
  static const providerDashboard = '/provider/dashboard';

  /// The provider portal opened on its requests tab, where a request is
  /// answered (a quote event tapped in the provider's chat).
  static const providerRequestsTab = '/provider/dashboard?tab=requests';

  /// The portal's «ملفي», where its services and packages are listed.
  static const providerProfileTab = '/provider/dashboard?tab=profile';
  static const providerProfileEdit = '/provider/profile/edit';

  /// His services and packages, opened from «ملفي» (D39).
  static const providerServices = '/provider/services';
  static const providerServiceNew = '/provider/services/new';

  /// His notices, each opening its request (p42).
  static const providerNotifications = '/provider/notifications';
  static const providerPackageNew = '/provider/packages/new';

  /// His work's photos by service, and where he works (p37).
  static const providerGallery = '/provider/gallery';

  /// His last 30 days (p39).
  static const providerPerformance = '/provider/performance';

  /// A month's agreed, paid and left on his bookings (p47, B-18).
  static const providerLedger = '/provider/ledger';

  /// His notifications and account (p40).
  static const providerSettings = '/provider/settings';

  /// A card of his profile to post (p48).
  static const providerShare = '/provider/share';

  /// One request as the provider sees it (p16, p19).
  static String providerRequest(String quoteRequestId) =>
      '/provider/requests/$quoteRequestId';

  /// p27: one review of his and his one reply (B-09).
  static String providerReview(String reviewId) =>
      '/provider/reviews/$reviewId';

  /// The provider's offer on a request (p17): send, edit or renew.
  static String providerRequestOffer(String quoteRequestId) =>
      '/provider/requests/$quoteRequestId/offer';
  static const notifications = '/notifications';

  /// The query a push tap adds to an inbox route: the notice to open.
  static const openNotificationParameter = 'open';
  static const inviteAccess = '/invites';
  static const inviteAppLinkHost = String.fromEnvironment(
    'AARAST_INVITE_HOST',
    defaultValue: 'aarast.shadowgardn.com',
  );
  static const inviteCustomScheme = String.fromEnvironment(
    'AARAST_INVITE_SCHEME',
    defaultValue: 'aarast',
  );
  static const inviteCustomSchemeHost = 'open';
  static String inviteDecision(String token) =>
      '/invites/${Uri.encodeComponent(token)}';
  static Uri inviteCustomLink(String token) => Uri(
    scheme: inviteCustomScheme,
    host: inviteCustomSchemeHost,
    pathSegments: ['invites', token],
  );
  static Uri inviteHttpsLink(String token) => Uri(
    scheme: 'https',
    host: inviteAppLinkHost,
    pathSegments: ['invites', token],
  );
  static const more = '/more';
  static const settings = '/settings';
  static const lockSettings = '/settings/lock';
  static const privacy = '/settings/privacy';

  /// D84 «فحص الاتصال»: what the app measured about reaching the server.
  static const connectionCheck = '/settings/connection';
  static const deleteAccount = '/settings/delete-account';
  static const support = '/support';
  static const supportFromProviderApplication =
      '$support?from=provider-application';
  static const supportFromProviderPortal = '$support?from=provider';
  static const supportFromProviderSettings = '$support?from=provider-settings';

  static String supportReturnLocation(Uri uri) =>
      switch (uri.queryParameters['from']) {
        'provider-application' => providerApply,
        'provider' => providerDashboard,
        'provider-settings' => providerSettings,
        _ => more,
      };
  static const guestOnboardingPreview = '/dev/guest-onboarding';

  static String authenticatedEntry(String? resumeLocation) {
    final resume = resumeLocation?.trim();
    if (resume == null ||
        resume.isEmpty ||
        !resume.startsWith('/') ||
        resume.startsWith('//') ||
        resume == home) {
      return home;
    }
    final uri = Uri.tryParse(resume);
    if (uri == null || uri.hasScheme || uri.hasAuthority) return home;
    return Uri(path: home, queryParameters: {'resume': resume}).toString();
  }

  /// f09 «قارن الملفين»: the two saved providers to compare.
  static String compareProviders(String first, String second) {
    return Uri(
      path: favoriteProviders,
      queryParameters: {'compare': '$first,$second'},
    ).toString();
  }

  static String providerDetails(String id, {String? weddingPlanId}) {
    final planId = weddingPlanId?.trim();
    if (planId == null || planId.isEmpty) return '/providers/$id';
    return Uri(
      path: '/providers/$id',
      queryParameters: {'weddingPlanId': planId},
    ).toString();
  }

  static String conversation(String id) {
    return '/conversations/$id';
  }

  static String quoteConversation(String quoteRequestId) {
    return '/quotes/$quoteRequestId/conversation';
  }

  static String providerQuoteRequest(String id) {
    return '/providers/$id/quote-request';
  }

  static String providerQuote(String id) {
    return '/providers/$id/quote';
  }

  static String weddingPlanDashboard(String id) {
    return '/wedding-plans/$id/dashboard';
  }

  /// b12 «مناسبات عرسك» (D65).
  static String planEvents(String id) {
    return '/wedding-plans/$id/events';
  }

  /// «أسبوع العرس» (D134): the page the home's card opens.
  static String weddingWeek(String id) {
    return '/wedding-plans/$id/week';
  }

  static String planCenter(String id) {
    return '/wedding-plans/$id/plan-center';
  }

  static String planAssistant(String id) {
    return '/wedding-plans/$id/assistant';
  }

  static String money(String id) {
    return '/wedding-plans/$id/money';
  }

  static String moneyBudget(String id) {
    return '/wedding-plans/$id/money/budget';
  }

  /// c05 «من وين»; with [sourceId], that source opens as it is reached;
  /// with [add], the new-source sheet opens (the «+», EXPERIENCE §1).
  static String moneyFunding(
    String id, {
    String? sourceId,
    bool add = false,
  }) {
    final path = '/wedding-plans/$id/money/funding';
    final query = {'source': ?sourceId, if (add) 'add': '1'};
    return query.isEmpty
        ? path
        : Uri(path: path, queryParameters: query).toString();
  }

  /// a06 for a plan that exists (b01's mahr step).
  static String moneyMahr(String id) {
    return '/wedding-plans/$id/money/mahr';
  }

  /// y08 «سلّمت المهر كامل», once per phone from the home.
  static String moneyMahrMoment(String id) {
    return '/wedding-plans/$id/money/mahr/moment';
  }

  /// w20 «مين دفع ايش» (G14).
  static String moneyPayers(String id) {
    return '/wedding-plans/$id/money/payers';
  }

  static String moneyCategoryCreate(String id) {
    return '/wedding-plans/$id/money/categories/create';
  }

  static String moneyCategoryDetails(String planId, String categoryId) {
    return '/wedding-plans/$planId/money/categories/$categoryId';
  }

  static String moneyCategoryEdit(String planId, String categoryId) {
    return '/wedding-plans/$planId/money/categories/$categoryId/edit';
  }

  /// [expense]: D107 «مصروف دفعته», paid in full the day it is recorded.
  static String moneyCostCreate(
    String planId, {
    String? categoryId,
    bool expense = false,
  }) {
    final query = {'categoryId': ?categoryId, if (expense) 'kind': 'expense'};
    return Uri(
      path: '/wedding-plans/$planId/money/costs/create',
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }

  static String moneyCostEdit(String planId, String costId) {
    return '/wedding-plans/$planId/money/costs/$costId/edit';
  }

  static String moneyCostDetails(String planId, String costId) {
    return '/wedding-plans/$planId/money/costs/$costId';
  }

  static String moneyPaymentCreate(String planId, String costId) {
    return '/wedding-plans/$planId/money/costs/$costId/payments/create';
  }

  static String moneyPaymentDetails(
    String planId,
    String paymentId, {
    String? costId,
  }) {
    return Uri(
      path: '/wedding-plans/$planId/money/payments/$paymentId',
      queryParameters: costId == null ? null : {'costId': costId},
    ).toString();
  }

  static String moneyReceipts(String planId) {
    return '/wedding-plans/$planId/money/receipts';
  }

  static String moneySchedulePay(
    String planId,
    String costId,
    String scheduleId,
  ) {
    return '/wedding-plans/$planId/money/costs/$costId/schedules/$scheduleId/pay';
  }

  static String tasks(String id) {
    return '/wedding-plans/$id/tasks';
  }

  static String createTask(String id) {
    return '/wedding-plans/$id/tasks/create';
  }

  static String taskDetails(String weddingPlanId, String taskId) {
    return '/wedding-plans/$weddingPlanId/tasks/$taskId';
  }

  /// Editing a task; [handOver] opens it on «لمين؟» («حوّلها لأحد ثاني»).
  static String editTask(
    String weddingPlanId,
    String taskId, {
    bool handOver = false,
  }) {
    final path = '/wedding-plans/$weddingPlanId/tasks/$taskId/edit';
    return handOver ? '$path?focus=who' : path;
  }

  static String timeline(String id) {
    return '/wedding-plans/$id/timeline';
  }

  static String sharing(String id) {
    return '/wedding-plans/$id/sharing';
  }

  static String guestInvite(String weddingPlanId, {bool reminder = false}) {
    return Uri(
      path: '/wedding-plans/$weddingPlanId/guests/invite',
      queryParameters: reminder ? {'mode': 'remind'} : null,
    ).toString();
  }

  /// D116: sending the invitations, the changes and the reminders, for one
  /// occasion's guests ([event]: an occasion beyond the wedding) and to one
  /// [audience] first (`new`, `change`, `remind`).
  static String guestSend(
    String weddingPlanId, {
    String? event,
    String? audience,
  }) {
    return Uri(
      path: '/wedding-plans/$weddingPlanId/guests/send',
      queryParameters: {'event': ?event, 'audience': ?audience},
    ).toString().replaceFirst(RegExp(r'\?$'), '');
  }

  /// e03 from the phone's contacts, or w28 a pasted list.
  static String guestImport(String weddingPlanId, {bool contacts = false}) {
    return Uri(
      path: '/wedding-plans/$weddingPlanId/guests/import',
      queryParameters: {'from': contacts ? 'contacts' : 'paste'},
    ).toString();
  }

  /// w38 «كم بيحضر؟»: the guests' answers so far.
  static String guestAttendance(String weddingPlanId) {
    return '/wedding-plans/$weddingPlanId/guests/attendance';
  }

  static String guestDetails(String weddingPlanId, String guestId) {
    return '/wedding-plans/$weddingPlanId/guests/view/$guestId';
  }

  static String guestList(String id) {
    return '/wedding-plans/$id/guests';
  }

  static String guestListAdd(String id) {
    return '/wedding-plans/$id/guests/add';
  }

  /// D116: the guests tab with its add menu opened once; each call carries
  /// a new request, so the same «+» opens it again.
  static String guestListAddMenu(String id) {
    return '/wedding-plans/$id/guests?add=${++_guestAddMenuRequests}';
  }

  static int _guestAddMenuRequests = 0;

  /// f04: one service of the wedding, its offers and its booking.
  static String providerRequests(
    String weddingPlanId, {
    String? itemKey,
    String? quoteId,
  }) {
    return Uri(
      path: '/wedding-plans/$weddingPlanId/providers/requests',
      queryParameters: {'item': ?itemKey, 'quote': ?quoteId},
    ).toString();
  }

  static String bookingMoment(String weddingPlanId, String quoteId) =>
      '/wedding-plans/$weddingPlanId/providers/booked/$quoteId';

  static String planReviews(String weddingPlanId, {String? providerId}) => Uri(
    path: '/wedding-plans/$weddingPlanId/providers/reviews',
    queryParameters: providerId == null ? null : {'provider': providerId},
  ).toString();

  static String planBookings(String weddingPlanId) =>
      '/wedding-plans/$weddingPlanId/providers/bookings';

  static String planProviders(String id, {String? quoteId}) {
    final normalizedQuoteId = quoteId?.trim();
    if (normalizedQuoteId == null || normalizedQuoteId.isEmpty) {
      return '/wedding-plans/$id/providers';
    }
    return Uri(
      path: '/wedding-plans/$id/providers',
      queryParameters: {'quoteId': normalizedQuoteId},
    ).toString();
  }

  static String planNotifications(String id) {
    return '/wedding-plans/$id/notifications';
  }

  static String contributionHistory(String id) {
    return '/wedding-plans/$id/contributions';
  }

  static String addSharedMember(String id) {
    return '/wedding-plans/$id/sharing/add';
  }

  static String editSharedMember(String weddingPlanId, String memberId) {
    return '/wedding-plans/$weddingPlanId/sharing/$memberId/edit';
  }

  static const sharedWeddingPlans = '/shared/wedding-plans';

  /// q19: what happened to a plan the participant helps in.
  static String sharedPlanState(String weddingPlanId) =>
      '$sharedWeddingPlans/${Uri.encodeComponent(weddingPlanId)}';

  /// The dev preview of the door: never served by a release build (R-02).
  static String? guestOnboardingRedirect(
    AppFeatureFlags flags, {
    bool release = kReleaseMode,
  }) {
    if (release) return welcome;
    if (flags.enableGuestFirstOnboarding) return null;
    return onboarding;
  }

  static GoRouter create({AppFeatureFlags flags = AppFeatureFlags.defaults}) {
    return PlanShellRouter(
      initialLocation: splash,
      errorBuilder: (context, state) {
        final safeLocation = safeRouterErrorLocation(state.uri);
        appLogEvent(
          'ROUTE_BLOCKED',
          category: AppLogCategory.navigation,
          targetRoute: safeLocation,
          reason: 'router_error',
          source: 'GoRouter.errorBuilder',
        );
        return RouterErrorScreen(error: state.error, location: safeLocation);
      },
      routes: [
        ..._entryRoutes(flags),
        ..._marketplaceRoutes(),
        ..._providerPortalRoutes(),
        ..._conversationRoutes(),
        ..._accountRoutes(),
        ..._planShellRoutes(),
        ..._weddingPlanRoutes(),
      ],
    );
  }
}

WeddingPlanRouteAccess weddingPlanRouteAccessForPath(String path) {
  final segments = Uri.tryParse(path)?.pathSegments ?? const <String>[];
  if (segments.length < 3 || segments.first != 'wedding-plans') {
    return WeddingPlanRouteAccess.unknown;
  }

  final section = segments[2];
  // D52: every member reads the tasks, the guests and the bookings. A tab's
  // root (and a task's own page) needs the plan only; the pages that write
  // need the section's right. The shell and a resume both read this one map.
  final tabRoot = segments.length == 3;
  return switch (section) {
    // The home is a tab's root too: its route hands a participant the
    // participant's home (`participantPlanTab`), never the owner's. Asking
    // for the owner here stopped a participant at «هذا القسم مو مفتوح لك»
    // from a reminder, from the shell's «الرئيسية» and from the phone's
    // back button (RA-MO-96).
    'dashboard' ||
    'plan-center' ||
    'events' ||
    'week' ||
    'notifications' ||
    'contributions' => WeddingPlanRouteAccess.viewPlan,
    'timeline' => WeddingPlanRouteAccess.manageTasks,
    'tasks' =>
      tabRoot || _isTaskPage(segments)
          ? WeddingPlanRouteAccess.viewPlan
          : WeddingPlanRouteAccess.manageTasks,
    'guests' =>
      tabRoot
          ? WeddingPlanRouteAccess.viewPlan
          : WeddingPlanRouteAccess.manageGuests,
    'providers' =>
      tabRoot
          ? WeddingPlanRouteAccess.viewPlan
          : WeddingPlanRouteAccess.manageProviders,
    'sharing' => WeddingPlanRouteAccess.inviteMembers,
    // RA-MO-180: where the money comes from, and the mahr, are the owner's
    // alone on the server; a member with money rights reached them by a link
    // and met «أضف مصدر», then a 404.
    'money' when segments.length > 3 && segments[3] == 'funding' =>
      WeddingPlanRouteAccess.ownerMoney,
    'money' when segments.length == 4 && segments[3] == 'mahr' =>
      WeddingPlanRouteAccess.ownerManageMoney,
    'money' when segments.length > 4 && segments[3] == 'mahr' =>
      WeddingPlanRouteAccess.ownerMoney,
    'money' =>
      _isReadOnlyMoneyPath(segments)
          ? WeddingPlanRouteAccess.viewMoney
          : _isSettlementMoneyPath(segments)
          ? WeddingPlanRouteAccess.settleMoney
          : WeddingPlanRouteAccess.manageMoney,
    _ => WeddingPlanRouteAccess.unknown,
  };
}

/// D112 (Q-21): the two pages that pay what was already agreed:
/// `…/money/costs/:costId/payments/create` (a payment on an agreement) and
/// `…/money/costs/:costId/schedules/:scheduleId/pay` (a date paid).
bool _isSettlementMoneyPath(List<String> segments) {
  if (segments.length < 7 || segments[3] != 'costs') return false;
  final tail = segments.sublist(5);
  return (tail.length == 2 && tail[0] == 'payments' && tail[1] == 'create') ||
      (tail.length == 3 && tail[0] == 'schedules' && tail[2] == 'pay');
}

/// `/wedding-plans/:id/tasks/:taskId`: a task read, not `create` or `edit`.
bool _isTaskPage(List<String> segments) =>
    segments.length == 4 && segments[3] != 'create';

bool _isReadOnlyMoneyPath(List<String> segments) {
  if (segments.length == 3) return true;
  // The mahr page is its form and nothing else (D112, Q-21).
  if (segments.last == 'mahr') return false;
  final mutationMarkers = {'create', 'edit', 'pay'};
  return !segments.any(mutationMarkers.contains);
}

@visibleForTesting
String safeRouterErrorLocation(Uri uri) {
  if (uri.pathSegments.isEmpty) return '/';
  return '/${uri.pathSegments.first}';
}

/// Visible router boundary for unknown routes and route-construction failures.
/// It deliberately offers an explicit escape to the welcome/selection flow
/// and never selects a context or redirects implicitly.
class RouterErrorScreen extends StatelessWidget {
  const RouterErrorScreen({
    required this.error,
    required this.location,
    super.key,
  });

  final Exception? error;
  final String location;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('router-error-boundary'),
      appBar: AppBar(title: const Text('لم نتمكن من فتح الصفحة')),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AarastV3Space.x6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.navigation, size: AarastV3Icon.hero),
                const SizedBox(height: AarastV3Space.x4),
                // RA-MO-123: a newcomer reaches this from a broken invite
                // link; it says what happened in plain words, to anyone,
                // without the address a programmer reads.
                const Text(
                  'هذا الرابط لا يفتح صفحة عندنا.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: JourneyType.pageTitle,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AarastV3Space.x2),
                const Text(
                  'ربما انقطع أثناء إرساله. لم يتغيّر شيء في حسابك، والبداية من هنا.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AarastV3Space.x5),
                FilledButton(
                  key: const Key('router-error-home-button'),
                  onPressed: () => context.go(AppRouter.home),
                  child: const Text('الصفحة الأولى'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
