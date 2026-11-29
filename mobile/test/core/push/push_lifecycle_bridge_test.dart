import 'dart:async';

import 'package:aarast_mobile/core/push/push_lifecycle_bridge.dart';
import 'package:aarast_mobile/core/push/push_messaging_gateway.dart';
import 'package:aarast_mobile/core/push/push_notifications_controller.dart';
import 'package:aarast_mobile/core/push/push_registration_api.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('null to null does not duplicate binding or navigation', (
    tester,
  ) async {
    final push = await _createPushController();
    final router = _RecordingRouter();
    addTearDown(push.close);
    addTearDown(router.dispose);

    await _pumpBridge(tester, push: push, router: router, userId: null);
    await _pumpBridge(tester, push: push, router: router, userId: null);

    expect(push.boundUserIds, isEmpty);
    expect(router.goCalls, isEmpty);
    // A first visit is not asked for notifications before an account.
    expect(push.permissionRequests, 0);
  });

  testWidgets('null to user-A binds user-A once', (tester) async {
    final push = await _createPushController();
    final router = _RecordingRouter();
    addTearDown(push.close);
    addTearDown(router.dispose);

    await _pumpBridge(tester, push: push, router: router, userId: null);
    await _pumpBridge(tester, push: push, router: router, userId: 'user-A');

    expect(push.boundUserIds, ['user-A']);
    // RA-MO-360, on purpose: the phone's question no longer comes with the
    // account (before the person has a reason to say yes); it comes at the
    // first reminder or plan, after one line (push_permission_moment_test).
    expect(push.permissionRequests, 0);
    await _pumpBridge(tester, push: push, router: router, userId: 'user-A');
    expect(push.permissionRequests, 0);
  });

  testWidgets('user-A to null unbinds once', (tester) async {
    final push = await _createPushController();
    final router = _RecordingRouter();
    addTearDown(push.close);
    addTearDown(router.dispose);

    await _pumpBridge(tester, push: push, router: router, userId: 'user-A');
    await _pumpBridge(tester, push: push, router: router, userId: null);

    expect(push.boundUserIds, ['user-A', null]);
  });

  testWidgets('user-A to user-B replaces binding once', (tester) async {
    final push = await _createPushController();
    final router = _RecordingRouter();
    addTearDown(push.close);
    addTearDown(router.dispose);

    await _pumpBridge(tester, push: push, router: router, userId: 'user-A');
    await _pumpBridge(tester, push: push, router: router, userId: 'user-B');

    expect(push.boundUserIds, ['user-A', 'user-B']);
  });

  testWidgets('pending tap before auth opens the inbox once after user-A', (
    tester,
  ) async {
    final push = await _createPushController()
      ..markNotificationsOpenPending();
    final router = _RecordingRouter();
    addTearDown(push.close);
    addTearDown(router.dispose);

    await _pumpBridge(tester, push: push, router: router, userId: null);
    expect(push.notificationsOpenClaims, 0);
    expect(router.goCalls, isEmpty);

    await _pumpBridge(tester, push: push, router: router, userId: 'user-A');

    expect(push.notificationsOpenClaims, 1);
    expect(router.goCalls, ['/notifications']);
  });

  // RA-MO-357: the push names its notice; the inbox opens it through its own
  // guards and marks it read, so the tap goes to the inbox naming it.
  testWidgets('a tap that names its notice opens the inbox on that notice', (
    tester,
  ) async {
    final push = await _createPushController()
      ..markNotificationsOpenPending(notificationId: 'n-1');
    final router = _RecordingRouter();
    addTearDown(push.close);
    addTearDown(router.dispose);

    await _pumpBridge(tester, push: push, router: router, userId: 'user-A');

    expect(router.goCalls, ['/notifications?open=n-1']);
  });

  testWidgets('a provider tap that names its notice opens it in his inbox', (
    tester,
  ) async {
    final push = await _createPushController()
      ..markNotificationsOpenPending(notificationId: 'n-1');
    final router = _RecordingRouter();
    addTearDown(push.close);
    addTearDown(router.dispose);

    await _pumpBridge(
      tester,
      push: push,
      router: router,
      userId: 'user-A',
      providerAccount: true,
    );

    expect(router.goCalls, ['/provider/notifications?open=n-1']);
  });

  testWidgets('an id that is not a plain id opens the inbox alone', (
    tester,
  ) async {
    final push = await _createPushController()
      ..markNotificationsOpenPending(notificationId: '../x?y=1');
    final router = _RecordingRouter();
    addTearDown(push.close);
    addTearDown(router.dispose);

    await _pumpBridge(tester, push: push, router: router, userId: 'user-A');

    expect(router.goCalls, ['/notifications']);
  });

  testWidgets('a provider account opens the provider inbox', (tester) async {
    final push = await _createPushController()
      ..markNotificationsOpenPending();
    final router = _RecordingRouter();
    addTearDown(push.close);
    addTearDown(router.dispose);

    await _pumpBridge(
      tester,
      push: push,
      router: router,
      userId: 'user-A',
      providerAccount: true,
    );

    expect(router.goCalls, ['/provider/notifications']);
  });

  // Audit MOB-07: the tap that opens a killed app is claimed on the first
  // frame after the account is known, before its contexts are read: a
  // provider's tap opened the couple's inbox.
  testWidgets('a provider tap waits for the account\'s contexts', (
    tester,
  ) async {
    final push = await _createPushController()
      ..markNotificationsOpenPending();
    final router = _RecordingRouter();
    final contexts = ValueNotifier<bool?>(null);
    addTearDown(push.close);
    addTearDown(router.dispose);
    addTearDown(contexts.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<PushNotificationsController>.value(
        value: push,
        child: MaterialApp(
          home: AarastPushLifecycleBridge(
            router: router,
            authenticatedUserId: 'user-A',
            isProviderAccount: () => contexts.value,
            accountChanges: contexts,
            child: const SizedBox(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(router.goCalls, isEmpty);
    expect(push.notificationsOpenClaims, 0);

    contexts.value = true;
    await tester.pump();
    await tester.pump();

    expect(router.goCalls, ['/provider/notifications']);
    expect(push.notificationsOpenClaims, 1);
  });

  testWidgets('a tap whose contexts never come opens the inbox in the end', (
    tester,
  ) async {
    final push = await _createPushController()
      ..markNotificationsOpenPending();
    final router = _RecordingRouter();
    addTearDown(push.close);
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<PushNotificationsController>.value(
        value: push,
        child: MaterialApp(
          home: AarastPushLifecycleBridge(
            router: router,
            authenticatedUserId: 'user-A',
            isProviderAccount: () => null,
            child: const SizedBox(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(router.goCalls, isEmpty);

    await tester.pump(AarastPushLifecycleBridge.accountWait);
    await tester.pump();

    expect(router.goCalls, ['/notifications']);
  });

  testWidgets('resume while user-A refreshes the existing binding once', (
    tester,
  ) async {
    final push = await _createPushController();
    final router = _RecordingRouter();
    addTearDown(push.close);
    addTearDown(router.dispose);

    await _pumpBridge(tester, push: push, router: router, userId: 'user-A');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(push.registrationRefreshes, 1);
  });

  testWidgets(
    'a foreground notification shows its toast although the bridge sits '
    'above the navigator, as in the app',
    (tester) async {
      final foreground =
          StreamController<PushForegroundNotification>.broadcast();
      final push = await _createPushController(foreground: foreground);
      addTearDown(push.close);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: SizedBox.shrink()),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<PushNotificationsController>.value(
          value: push,
          child: MaterialApp.router(
            routerConfig: router,
            builder: (context, child) => AarastPushLifecycleBridge(
              router: router,
              authenticatedUserId: 'user-A',
              child: child!,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(router.routerDelegate.navigatorKey.currentContext, isNotNull);

      foreground.add(
        const PushForegroundNotification(
          title: 'وصلك عرض سعر',
          message: 'قاعة سبأ أرسلت عرضها',
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('وصلك عرض سعر'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
    },
  );

  testWidgets('dispose cancels the foreground subscription once', (
    tester,
  ) async {
    var foregroundCancellations = 0;
    final foreground = StreamController<PushForegroundNotification>.broadcast(
      onCancel: () => foregroundCancellations += 1,
    );
    final push = await _createPushController(foreground: foreground);
    final router = _RecordingRouter();
    addTearDown(push.close);
    addTearDown(router.dispose);

    await _pumpBridge(tester, push: push, router: router, userId: 'user-A');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    expect(foregroundCancellations, 1);
  });
}

Future<void> _pumpBridge(
  WidgetTester tester, {
  required _FakePushController push,
  required _RecordingRouter router,
  required String? userId,
  bool providerAccount = false,
}) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<PushNotificationsController>.value(
      value: push,
      child: MaterialApp(
        home: AarastPushLifecycleBridge(
          router: router,
          authenticatedUserId: userId,
          isProviderAccount: () => providerAccount,
          child: const SizedBox(key: Key('push-bridge-child')),
        ),
      ),
    ),
  );
  await tester.pump();
}

Future<_FakePushController> _createPushController({
  StreamController<PushForegroundNotification>? foreground,
}) async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  return _FakePushController(
    preferences,
    foreground ?? StreamController<PushForegroundNotification>.broadcast(),
  );
}

class _FakePushController extends PushNotificationsController {
  _FakePushController(SharedPreferences preferences, this._foreground)
    : super(
        preferences: preferences,
        gateway: const _UnavailablePushGateway(),
        registrationApi: const _NoopPushRegistry(),
      );

  final StreamController<PushForegroundNotification> _foreground;
  final List<String?> boundUserIds = [];
  int permissionRequests = 0;
  int registrationRefreshes = 0;
  int notificationsOpenClaims = 0;
  bool _notificationsOpenPending = false;

  @override
  Stream<PushForegroundNotification> get foregroundNotifications =>
      _foreground.stream;

  @override
  bool get hasPendingNotificationsOpen => _notificationsOpenPending;

  @override
  Future<void> requestPermissionOnFirstOpen() async {
    permissionRequests += 1;
  }

  @override
  Future<void> bindAuthenticatedUser(String? userId) async {
    boundUserIds.add(userId);
  }

  @override
  Future<void> refreshCurrentRegistration() async {
    registrationRefreshes += 1;
  }

  @override
  PushNotificationTap? claimNotificationsOpen() {
    if (!_notificationsOpenPending) return null;
    notificationsOpenClaims += 1;
    _notificationsOpenPending = false;
    notifyListeners();
    return _pendingTap;
  }

  PushNotificationTap _pendingTap = const PushNotificationTap();

  void markNotificationsOpenPending({String? notificationId}) {
    _pendingTap = PushNotificationTap(notificationId: notificationId);
    _notificationsOpenPending = true;
    notifyListeners();
  }

  Future<void> close() async {
    dispose();
    await _foreground.close();
  }
}

class _RecordingRouter implements GoRouter {
  final List<String> goCalls = [];

  @override
  void go(String location, {Object? extra}) {
    goCalls.add(location);
  }

  @override
  void dispose() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnavailablePushGateway implements PushMessagingGateway {
  const _UnavailablePushGateway();

  @override
  bool get isAvailable => false;

  @override
  Stream<PushForegroundNotification> get foregroundNotifications =>
      const Stream<PushForegroundNotification>.empty();

  @override
  Stream<PushNotificationTap> get notificationTaps =>
      const Stream<PushNotificationTap>.empty();

  @override
  Stream<void> get tokenChanges => const Stream<void>.empty();

  @override
  Future<PushAuthorizationStatus> authorizationStatus() async =>
      PushAuthorizationStatus.denied;

  @override
  Future<PushNotificationTap?> consumeInitialNotificationTap() async => null;

  @override
  Future<int?> androidSdkInt() async => null;

  @override
  Future<String> ensureRegistrationAndGetInstallationId() async => '';

  @override
  Future<void> initialize() async {}

  @override
  Future<PushAuthorizationStatus> requestPermission() async =>
      PushAuthorizationStatus.denied;
}

class _NoopPushRegistry implements PushInstallationRegistry {
  const _NoopPushRegistry();

  @override
  Future<void> registerAndroid(String fid, {CancelToken? cancelToken}) async {}

  @override
  Future<void> unregisterAndroid(
    String fid, {
    CancelToken? cancelToken,
    String? bearerToken,
  }) async {}
}
