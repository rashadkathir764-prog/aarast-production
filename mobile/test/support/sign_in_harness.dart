import 'dart:convert';

import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/offline/local_database_json.dart';
import 'package:aarast_mobile/core/offline/offline_sync_service.dart';
import 'package:aarast_mobile/core/session/safe_user.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/features/auth/data/auth_repository.dart';
import 'package:aarast_mobile/features/auth/data/native_account_provider.dart';
import 'package:aarast_mobile/features/auth/providers/auth_controller.dart';
import 'package:aarast_mobile/features/auth/widgets/sign_in_alternatives.dart'
    show ProviderLogo;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_text_scale.dart';

// D139: the sign-in's boundaries replaced, and only them: the server (an
// HTTP adapter answering by route) and Google's and Apple's own windows
// ([FakeNativeAccounts]). The repository, the controller, the offline store
// and the screens are the app's own.

/// One request the app sent: its method, path and JSON body.
typedef SentRequest = ({String method, String path, Map<String, dynamic> body});

/// One answer: an HTTP status and a JSON body.
typedef ServerAnswer = (int, Map<String, dynamic>);

/// The server, answering each `METHOD /path` by [routes]; anything else is a
/// 404. Every request is kept in [sent].
class ScriptedServer implements HttpClientAdapter {
  ScriptedServer(
    Map<String, ServerAnswer Function(Map<String, dynamic>)> routes,
  ) : routes = {...routes};

  final Map<String, ServerAnswer Function(Map<String, dynamic> body)> routes;
  final List<SentRequest> sent = [];

  List<String> get paths => [for (final request in sent) request.path];

  SentRequest? last(String path) =>
      sent.lastWhere((r) => r.path == path, orElse: () => _none);

  static const SentRequest _none = (method: '', path: '', body: {});

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final data = options.data;
    final body = data is Map
        ? Map<String, dynamic>.from(data)
        : data is String && data.isNotEmpty
        ? Map<String, dynamic>.from(jsonDecode(data) as Map)
        : <String, dynamic>{};
    sent.add((method: options.method, path: options.path, body: body));
    final route = routes['${options.method} ${options.path}'];
    final (status, json) = route == null
        ? (404, <String, dynamic>{'message': 'Cannot ${options.method}'})
        : route(body);
    return ResponseBody.fromString(
      jsonEncode(json),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// The server's account as it answers a sign-in.
Map<String, dynamic> accountJson(
  String id, {
  String name = 'ريم',
  String? phone,
  String? email,
}) => {
  'id': id,
  'name': name,
  'phone': ?phone,
  'email': ?email,
  'role': 'USER',
  'status': 'ACTIVE',
};

/// A sign-in's answer: a session for [id].
ServerAnswer sessionFor(String id, {bool existing = true, String? phone}) => (
  200,
  {
    'accessToken': 'access-$id',
    'refreshToken': 'refresh-$id',
    'refreshTokenExpiresAt': '2027-01-01T00:00:00.000Z',
    'existingAccount': existing,
    'user': accountJson(id, phone: phone),
  },
);

/// The answer to `GET /api/v1/auth/methods`.
ServerAnswer methodsOn({
  bool google = true,
  bool apple = true,
  bool email = true,
}) => (200, {'google': google, 'apple': apple, 'email': email});

/// The sign-in's other ways as an Android phone sees them today (D139):
/// the server has Google and the email on and Apple off (until the Apple
/// membership is active). Pictures of the sign-in draw this, not a failed
/// read. Pass the client to the repository with a [FakeNativeAccounts].
ApiClient androidSignInMethods(ApiClient client) {
  client.dio.httpClientAdapter = ScriptedServer({
    'GET /api/v1/auth/methods': (_) => methodsOn(apple: false),
  });
  return client;
}

/// Decodes Google's mark (a picture) in real time, so a golden draws it.
Future<void> decodeSignInMarks(WidgetTester tester) async {
  final context = tester.element(find.byType(MaterialApp).first);
  await tester.runAsync(() async {
    for (final asset in const [
      ProviderLogo.googleAsset,
      ProviderLogo.appleAsset,
    ]) {
      await precacheImage(AssetImage(asset), context);
    }
  });
  await tester.pump();
}

/// Google's and Apple's windows, as a test sets them: on [platform], with
/// Google's client set up or not, answering each provider with a credential,
/// null (closed) or a failure.
class FakeNativeAccounts extends NativeAccountProvider {
  FakeNativeAccounts({
    this.on = TargetPlatform.android,
    this.configured = true,
    Map<String, Object?>? answers,
  }) : answers = answers ?? {};

  final TargetPlatform on;
  final bool configured;

  /// Per provider: an [AccountCredential], null for a closed window, or a
  /// [NativeSignInFailure] to throw.
  final Map<String, Object?> answers;
  final List<String> opened = [];

  @override
  TargetPlatform? get platform => on;

  @override
  bool get googleConfigured => configured;

  /// What Google's quiet sign-in brings back on the sign-in's opening; null
  /// (nothing) unless a test sets it, so pictures and other tests never sign
  /// in by themselves.
  AccountCredential? returning;
  int returningAsked = 0;

  @override
  Future<AccountCredential?> chooseReturningGoogle() async {
    returningAsked += 1;
    return returning;
  }

  @override
  Future<AccountCredential?> choose(String provider) async {
    opened.add(provider);
    final answer = answers.containsKey(provider)
        ? answers[provider]
        : (
            provider: provider,
            credential: '$provider-credential-0123456789',
            name: null,
            email: provider == 'google' ? 'reem@gmail.com' : null,
          );
    if (answer is NativeSignInFailure) throw answer;
    return answer as AccountCredential?;
  }
}

/// The app's auth stack over [server] and [native], with a real offline
/// store when [offline] is true.
class SignInHarness {
  SignInHarness._(this.server, this.native, this.auth, this.storage, this.sync);

  final ScriptedServer server;
  final FakeNativeAccounts native;
  final AuthController auth;
  final AuthStorage storage;
  final OfflineSyncService? sync;

  /// With [signedIn], the phone holds that account's session and the server
  /// answers `GET /api/v1/auth/me` with it.
  static Future<SignInHarness> create({
    required ScriptedServer server,
    FakeNativeAccounts? native,
    bool offline = false,
    Map<String, Object> preferences = const {},
    Map<String, dynamic>? signedIn,
  }) async {
    SharedPreferences.setMockInitialValues(preferences);
    final prefs = await SharedPreferences.getInstance();
    final storage = AuthStorage(prefs);
    if (signedIn != null) {
      server.routes['GET /api/v1/auth/me'] ??= (_) => (200, signedIn);
      await storage.saveSession(
        accessToken: 'access-signed-in',
        refreshToken: 'refresh-signed-in',
        user: SafeUser.fromJson(signedIn),
      );
    }
    final api = ApiClient(tokenProvider: storage.readAccessToken)
      ..dio.httpClientAdapter = server;
    OfflineSyncService? sync;
    if (offline) {
      final database = JsonLocalDatabase(prefs);
      await database.initialize();
      sync = OfflineSyncService(database: database, apiClient: api);
    }
    final fake = native ?? FakeNativeAccounts();
    final auth = AuthController(
      AuthRepository(api, storage, fake),
      offlineSyncService: sync,
    );
    await auth.restoreSession();
    addTearDown(auth.dispose);
    return SignInHarness._(server, fake, auth, storage, sync);
  }

  List<ChangeNotifierProvider<ChangeNotifier>> get providers => [
    ChangeNotifierProvider<AuthController>.value(value: auth),
    if (sync case final sync?)
      ChangeNotifierProvider<OfflineSyncService>.value(value: sync),
  ];
}

/// Lets a sign-in run its frames while a spinner turns (a button waiting on
/// a question never settles).
/// A harness made in real time ([WidgetTester.runAsync]) answers in real
/// time too, so each frame also lets a moment of real time pass.
Future<void> pumpFrames(WidgetTester tester, {int frames = 10}) async {
  for (var i = 0; i < frames; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Pumps [home] at [width] points (and the app's text size [textScale]) in
/// right-to-left Arabic, under [providers].
Future<void> pumpPhone(
  WidgetTester tester,
  Widget home, {
  required List<ChangeNotifierProvider<ChangeNotifier>> providers,
  double width = 320,
  double height = 760,
  double textScale = 1.3,
  bool settle = true,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiProvider(
      providers: providers,
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: appTextScaler(textScale)),
          child: child!,
        ),
        home: home,
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
}
