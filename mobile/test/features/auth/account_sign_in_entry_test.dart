import 'dart:async';

import 'package:aarast_mobile/core/l10n/aarast_text.dart';
import 'package:aarast_mobile/core/experience_v3/aarast_journey.dart'
    show JourneyButton;
import 'package:aarast_mobile/core/widgets/aarast_loading_state.dart'
    show AarastInlineSpinner;
import 'package:aarast_mobile/features/auth/widgets/provider_continue_button.dart';
import 'package:aarast_mobile/core/network/server_reachability.dart';
import 'package:provider/provider.dart';
import 'package:aarast_mobile/features/auth/data/native_account_provider.dart';
import 'package:aarast_mobile/features/auth/providers/auth_controller.dart';
import 'package:aarast_mobile/features/auth/screens/email_sign_in_screen.dart';
import 'package:aarast_mobile/features/auth/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart'
    show GoogleSignInExceptionCode;
import 'package:sign_in_with_apple/sign_in_with_apple.dart'
    show AuthorizationErrorCode;

import '../../support/preview_fonts.dart';
import '../../support/sign_in_harness.dart';

// D139: the sign-in screen. The number and its WhatsApp code first, as
// before; under them «أو», Google and Apple as two round marks, and the email
// as a link. Only the ways the server has on and this phone can run show,
// never greyed out. At 320 points and text 1.3, as the smallest phone.

const _google = 'المتابعة باستخدام Google';
const _apple = 'المتابعة باستخدام Apple';
const _email = 'الدخول بالبريد الإلكتروني';

Future<SignInHarness> _signIn(
  WidgetTester tester, {
  TargetPlatform on = TargetPlatform.android,
  ServerAnswer? methods,
  Map<String, Object?>? answers,
  Map<String, ServerAnswer Function(Map<String, dynamic>)> routes = const {},
  Widget screen = const LoginScreen(),
  Map<String, Object> preferences = const {},
}) async {
  final server = ScriptedServer({
    'GET /api/v1/auth/methods': (_) => methods ?? methodsOn(),
    ...routes,
  });
  final harness = await SignInHarness.create(
    server: server,
    native: FakeNativeAccounts(on: on, answers: answers),
    preferences: preferences,
  );
  await pumpPhone(tester, screen, providers: harness.providers);
  return harness;
}

/// The label a screen reader reads for a mark (the widget's own word, as
/// D139 asks of each round button).
/// Google's window, held open until the test closes it.
class _HeldNative extends FakeNativeAccounts {
  _HeldNative(this.window);

  final Future<AccountCredential?> window;

  @override
  Future<AccountCredential?> choose(String provider) {
    opened.add(provider);
    return window;
  }
}

Finder _semantics(String label) => find.byWidgetPredicate(
  (widget) => widget is Semantics && widget.properties.label == label,
);

void main() {
  setUpAll(loadPreviewAppFonts);

  group('which ways show', () {
    // Rashad (2026-12-09): Google and the mail came a moment after the
    // page. The server's last answer shows in the page's first frame; its
    // fresh answer then replaces it.
    testWidgets('the ways the server last said show at once, then its answer', (
      tester,
    ) async {
      final server = ScriptedServer({
        'GET /api/v1/auth/methods': (_) =>
            methodsOn(apple: false, email: false),
      });
      final harness = await SignInHarness.create(
        server: server,
        native: FakeNativeAccounts(),
        preferences: {
          'aarast_sign_in_methods_on': ['google', 'email'],
        },
      );
      await pumpPhone(
        tester,
        const LoginScreen(),
        providers: harness.providers,
        settle: false,
      );
      expect(_semantics(_google), findsOneWidget);
      expect(find.text(_email), findsOneWidget);

      await tester.pumpAndSettle();
      expect(_semantics(_google), findsOneWidget);
      expect(find.text(_email), findsNothing, reason: 'the server said off');
      expect(harness.storage.readSignInMethodsOn(), ['google']);
    });

    testWidgets('Android: Google and the email, never Apple, nothing greyed', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _signIn(tester);

      expect(find.text('أو'), findsOneWidget);
      expect(_semantics(_google), findsOneWidget);
      expect(_semantics(_apple), findsNothing);
      expect(find.text(_email), findsOneWidget);
      expect(find.textContaining('غير متاح'), findsNothing);
      // The phone sign-in stays first and whole (D75).
      expect(find.byKey(const ValueKey('login-phone')), findsOneWidget);
      expect(find.text('ليس عندك حساب؟ ابدأ من هنا'), findsOneWidget);
      final google = tester.getSize(
        find.byKey(const ValueKey('sign-in-google')),
      );
      // As wide as the main button, at least one touch target tall.
      expect(
        google.width,
        tester.getSize(find.byKey(const ValueKey('login-submit'))).width,
      );
      expect(google.height, greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });

    testWidgets('iOS with Apple on: Google, then Apple under it, read out '
        'by their own words', (tester) async {
      final semantics = tester.ensureSemantics();
      await _signIn(tester, on: TargetPlatform.iOS);

      final google = find.byKey(const ValueKey('sign-in-google'));
      final apple = find.byKey(const ValueKey('sign-in-apple'));
      expect(_semantics(_google), findsOneWidget);
      expect(_semantics(_apple), findsOneWidget);
      expect(
        tester.getSemantics(apple),
        matchesSemantics(
          label: _apple,
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getTopLeft(google).dy,
        lessThan(tester.getTopLeft(apple).dy),
      );
      expect(tester.getCenter(google).dx, tester.getCenter(apple).dx);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });

    testWidgets('iOS without Apple: Google hides too (App Store rule 4.8)', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _signIn(
        tester,
        on: TargetPlatform.iOS,
        methods: methodsOn(apple: false),
      );

      expect(_semantics(_google), findsNothing);
      expect(_semantics(_apple), findsNothing);
      expect(find.text(_email), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('a way the server has off is hidden; none left, no «أو»', (
      tester,
    ) async {
      await _signIn(
        tester,
        methods: methodsOn(google: false, apple: false, email: false),
      );

      expect(find.text('أو'), findsNothing);
      expect(find.byKey(const ValueKey('sign-in-alternatives')), findsNothing);
      expect(find.byKey(const ValueKey('login-phone')), findsOneWidget);
    });

    testWidgets('a list that could not be read hides the other ways, says '
        'nothing, and is read again when the connection returns', (
      tester,
    ) async {
      var answer = (503, <String, dynamic>{'message': 'busy'});
      final server = ScriptedServer({
        'GET /api/v1/auth/methods': (_) => answer,
      });
      final harness = await SignInHarness.create(
        server: server,
        native: FakeNativeAccounts(),
      );
      final reachability = ServerReachability()
        ..noteFailure(
          ReachabilityFailure(
            cause: ReachabilityCause.noNetwork,
            at: DateTime(2026, 11, 29),
          ),
        );
      addTearDown(reachability.dispose);
      await pumpPhone(
        tester,
        const LoginScreen(),
        providers: [
          ...harness.providers,
          ChangeNotifierProvider<ServerReachability>.value(value: reachability),
        ],
      );

      // The number's way stays whole; nothing says the list failed.
      expect(find.byKey(const ValueKey('sign-in-alternatives')), findsNothing);
      expect(find.text('أو'), findsNothing);
      expect(find.textContaining('طرق الدخول الأخرى'), findsNothing);
      expect(find.text('أعد المحاولة'), findsNothing);
      expect(find.byKey(const ValueKey('login-phone')), findsOneWidget);

      answer = methodsOn(apple: false);
      reachability.noteReached();
      await tester.pumpAndSettle();

      expect(
        harness.server.paths.where((p) => p == '/api/v1/auth/methods'),
        hasLength(2),
      );
      expect(find.byKey(const ValueKey('sign-in-google')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a server older than the app (404) offers the number alone', (
      tester,
    ) async {
      await _signIn(tester, methods: (404, {'message': 'Cannot GET'}));

      expect(
        find.byKey(const ValueKey('sign-in-methods-failed')),
        findsNothing,
      );
      expect(find.text('أو'), findsNothing);
    });
  });

  group('Google and Apple', () {
    testWidgets('one tap signs in with what Google handed over', (
      tester,
    ) async {
      final harness = await _signIn(
        tester,
        routes: {
          'POST /api/v1/auth/provider': (_) => sessionFor('user-google'),
        },
      );

      await tester.tap(find.byKey(const ValueKey('sign-in-google')));
      await tester.pumpAndSettle();

      final sent = harness.server.last('/api/v1/auth/provider')!;
      expect(sent.body['provider'], 'google');
      expect(sent.body['credential'], 'google-credential-0123456789');
      // Google's address stays on the phone.
      expect(sent.body.containsKey('email'), isFalse);
      expect(harness.auth.status, AuthStatus.authenticated);
      expect(harness.auth.user?.id, 'user-google');
      expect(harness.storage.readSignInMethod(), 'google');
    });

    testWidgets('closing Google\'s window says nothing and sends nothing', (
      tester,
    ) async {
      final harness = await _signIn(tester, answers: {'google': null});

      await tester.tap(find.byKey(const ValueKey('sign-in-google')));
      await tester.pumpAndSettle();

      expect(harness.native.opened, ['google']);
      expect(harness.server.paths, isNot(contains('/api/v1/auth/provider')));
      expect(harness.auth.errorMessage, isNull);
      expect(find.byKey(const ValueKey('login-error')), findsNothing);
    });

    testWidgets('no Google account on the phone is said as such, with a way '
        'out, never as our fault', (tester) async {
      final harness = await _signIn(
        tester,
        answers: {
          'google': const NativeSignInFailure(
            'google',
            NativeSignInFailureKind.noAccount,
            'unknownError',
          ),
        },
      );

      await tester.tap(find.byKey(const ValueKey('sign-in-google')));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'لم يجد Google حسابًا على هذا الجوال. أضف حسابك من إعدادات الجوال، '
          'أو ادخل برقم جوالك.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('الخلل من عندنا'), findsNothing);
      expect(harness.server.paths, isNot(contains('/api/v1/auth/provider')));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a Gmail that already has an account made with email opens '
        'the email code with that address', (tester) async {
      await _signIn(
        tester,
        routes: {
          'POST /api/v1/auth/provider': (_) =>
              (409, {'code': 'AUTH_LINK_FROM_EMAIL', 'message': 'linked'}),
        },
      );

      await tester.tap(find.byKey(const ValueKey('sign-in-google')));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('البريد reem@gmail.com مسجّل'),
        findsOneWidget,
      );
      final action = find.byKey(const ValueKey('sign-in-by-email-instead'));
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();

      expect(find.byType(EmailSignInScreen), findsOneWidget);
      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.controller.text, 'reem@gmail.com');
      expect(tester.takeException(), isNull);
    });
  });

  group('the email', () {
    testWidgets('the link opens the code screen, whose code signs in', (
      tester,
    ) async {
      final harness = await _signIn(
        tester,
        routes: {
          'POST /api/v1/auth/email/code': (_) =>
              (200, {'deliveryStatus': 'ACCEPTED'}),
          'POST /api/v1/auth/email/verify': (_) => sessionFor('user-mail'),
        },
      );

      await tester.ensureVisible(find.text(_email));
      await tester.tap(find.text(_email));
      await tester.pumpAndSettle();
      expect(find.byType(EmailSignInScreen), findsOneWidget);

      await tester.enterText(find.byType(EditableText), ' reem@mail.test ');
      await tester.tap(find.byKey(const ValueKey('account-code-submit')));
      await tester.pumpAndSettle();
      expect(find.text('أرسلنا رمزًا إلى reem@mail.test'), findsOneWidget);

      await tester.enterText(find.byType(EditableText), '١٢٣٤٥٦');
      await tester.tap(find.byKey(const ValueKey('account-code-submit')));
      await tester.pumpAndSettle();

      expect(harness.server.last('/api/v1/auth/email/verify')!.body, {
        'email': 'reem@mail.test',
        'code': '123456',
      });
      expect(harness.auth.status, AuthStatus.authenticated);
      expect(tester.takeException(), isNull);
    });
  });

  group('x18, an expired session', () {
    /// The phone held [method]'s session and the server refused it.
    Future<SignInHarness> expiredBy(
      WidgetTester tester,
      String method, {
      TargetPlatform on = TargetPlatform.android,
    }) async {
      final server = ScriptedServer({
        'GET /api/v1/auth/methods': (_) => methodsOn(),
        'GET /api/v1/auth/me': (_) => (401, {'message': 'Unauthorized'}),
        'POST /api/v1/auth/provider': (_) => sessionFor('user-1'),
      });
      // The session's end runs its own deadlines (the sign-out's two
      // seconds), so it runs in real time.
      final harness = (await tester.runAsync(
        () => SignInHarness.create(
          server: server,
          native: FakeNativeAccounts(on: on),
          preferences: {'aarast_sign_in_method': method},
          signedIn: accountJson('user-1'),
        ),
      ))!;
      expect(harness.auth.sessionExpired, isTrue);
      expect(harness.auth.expiredSessionMethod, method);
      await pumpPhone(
        tester,
        const LoginScreen(sessionExpired: true),
        providers: harness.providers,
      );
      return harness;
    }

    testWidgets('the Apple it signed in with goes first, marked «آخر دخول»', (
      tester,
    ) async {
      final harness = await expiredBy(tester, 'apple', on: TargetPlatform.iOS);

      final apple = find.byKey(const ValueKey('sign-in-apple'));
      final google = find.byKey(const ValueKey('sign-in-google'));
      expect(
        tester.getTopLeft(apple).dy,
        lessThan(tester.getTopLeft(google).dy),
      );
      final chip = find.byKey(const ValueKey('sign-in-last-used'));
      expect(chip, findsOneWidget);
      expect(find.text('آخر دخول'), findsOneWidget);
      // On Apple's button's top edge, at its start corner (the right in
      // Arabic), outside its content.
      final chipBox = tester.getRect(chip);
      final appleBox = tester.getRect(apple);
      expect(chipBox.center.dy, moreOrLessEquals(appleBox.top, epsilon: 6));
      expect(chipBox.right, greaterThan(appleBox.center.dx));
      // The number's field and main button stay above the other ways.
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('login-submit'))).dy,
        lessThan(appleBox.top),
      );

      await tester.tap(apple);
      await pumpFrames(tester);
      expect(harness.native.opened, ['apple']);
      expect(harness.auth.user?.id, 'user-1');
      expect(tester.takeException(), isNull);
    });

    testWidgets('a number\'s session puts no chip anywhere: the number is '
        'the first way in, and its own number is already typed', (
      tester,
    ) async {
      await expiredBy(tester, 'phone');

      expect(find.byKey(const ValueKey('sign-in-last-used')), findsNothing);
      expect(find.text('آخر دخول'), findsNothing);
      expect(find.text('ادخل مجددًا'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('the buttons of Google and Apple', () {
    testWidgets('while busy a spinner shows at the end; the words stay and '
        'nothing can be pressed', (tester) async {
      final semantics = tester.ensureSemantics();
      final window = Completer<AccountCredential?>();
      final server = ScriptedServer({
        'GET /api/v1/auth/methods': (_) => methodsOn(),
      });
      final native = _HeldNative(window.future);
      final harness = await SignInHarness.create(
        server: server,
        native: native,
      );
      await pumpPhone(
        tester,
        const LoginScreen(),
        providers: harness.providers,
      );

      final google = find.byKey(const ValueKey('sign-in-google'));
      await tester.tap(google);
      await tester.pump();

      expect(find.byKey(const ValueKey('sign-in-google-busy')), findsOneWidget);
      expect(
        find.descendant(of: google, matching: find.text(_google)),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(google),
        matchesSemantics(
          label: _google,
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      // The spinner sits at the button's end (the left in Arabic).
      expect(
        tester
            .getRect(find.byKey(const ValueKey('sign-in-google-busy')))
            .center
            .dx,
        lessThan(tester.getRect(google).center.dx),
      );
      // The page's own button waits greyed: Google's wait is not its own
      // (Rashad, 2026-12-09: «أرسل الرمز» spun beside Google's).
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('login-submit')),
          matching: find.byType(AarastInlineSpinner),
        ),
        findsNothing,
      );
      expect(
        tester
            .widget<JourneyButton>(find.byKey(const ValueKey('login-submit')))
            .onPressed,
        isNull,
      );

      window.complete(null);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('sign-in-google-busy')), findsNothing);
      semantics.dispose();
    });

    for (final width in [320.0, 390.0]) {
      testWidgets('layout C at $width: the field, its button, «أو», the '
          'buttons, the email; nothing overflows', (tester) async {
        final harness = await SignInHarness.create(
          server: ScriptedServer({
            'GET /api/v1/auth/methods': (_) => methodsOn(),
          }),
          native: FakeNativeAccounts(on: TargetPlatform.iOS),
        );
        await pumpPhone(
          tester,
          const LoginScreen(),
          providers: harness.providers,
          width: width,
          textScale: width == 320 ? 1.3 : 1,
        );

        double top(String key) =>
            tester.getTopLeft(find.byKey(ValueKey(key))).dy;
        expect(top('login-phone'), lessThan(top('login-submit')));
        expect(
          top('login-submit'),
          lessThan(tester.getTopLeft(find.text('أو')).dy),
        );
        expect(
          tester.getTopLeft(find.text('أو')).dy,
          lessThan(top('sign-in-google')),
        );
        expect(top('sign-in-google'), lessThan(top('sign-in-apple')));
        expect(top('sign-in-apple'), lessThan(top('sign-in-email')));
        // The same size for both.
        expect(
          tester.getSize(find.byKey(const ValueKey('sign-in-google'))),
          tester.getSize(find.byKey(const ValueKey('sign-in-apple'))),
        );
        expect(
          tester.getSize(find.byKey(const ValueKey('sign-in-google'))).height,
          greaterThanOrEqualTo(48),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('with the keyboard up at 320 and text 1.3, the main button '
        'stays in sight', (tester) async {
      final harness = await SignInHarness.create(
        server: ScriptedServer({
          'GET /api/v1/auth/methods': (_) => methodsOn(),
        }),
      );
      await pumpPhone(
        tester,
        const LoginScreen(sessionExpired: true, initialPhone: '777123456'),
        providers: harness.providers,
      );
      await tester.showKeyboard(
        find.byKey(const ValueKey('journey-phone-input')),
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();

      final submit = tester.getRect(find.byKey(const ValueKey('login-submit')));
      expect(submit.bottom, lessThanOrEqualTo(760 - 320));
      expect(submit.top, greaterThanOrEqualTo(0));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the «آخر دخول» chip sits at the start corner in either '
        'direction', (tester) async {
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Directionality(
              textDirection: direction,
              child: Center(
                child: SizedBox(
                  width: 300,
                  child: ProviderContinueButton(
                    provider: 'google',
                    busy: false,
                    lastUsed: true,
                    onTap: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        final chip = tester.getRect(
          find.byKey(const ValueKey('sign-in-last-used')),
        );
        final button = tester.getRect(
          find.byKey(const ValueKey('sign-in-google')),
        );
        if (direction == TextDirection.rtl) {
          expect(chip.right, greaterThan(button.center.dx));
        } else {
          expect(chip.left, lessThan(button.center.dx));
        }
      }
    });
  });

  group('a returning Google account (Android)', () {
    testWidgets('signs in by itself when the sign-in opens', (tester) async {
      final native = FakeNativeAccounts()
        ..returning = (
          provider: 'google',
          credential: 'google-returning-credential-0123',
          name: null,
          email: 'reem@gmail.com',
        );
      final harness = await SignInHarness.create(
        server: ScriptedServer({
          'GET /api/v1/auth/methods': (_) => methodsOn(),
          'POST /api/v1/auth/provider': (_) => sessionFor('user-back'),
        }),
        native: native,
      );
      await pumpPhone(
        tester,
        const LoginScreen(),
        providers: harness.providers,
      );
      await pumpFrames(tester);

      expect(native.returningAsked, 1);
      expect(
        harness.server.last('/api/v1/auth/provider')!.body['credential'],
        'google-returning-credential-0123',
      );
      expect(harness.auth.user?.id, 'user-back');
      // No chooser was opened.
      expect(native.opened, isEmpty);
    });

    testWidgets('nothing comes back: nothing happens, nothing is said', (
      tester,
    ) async {
      final native = FakeNativeAccounts();
      final harness = await SignInHarness.create(
        server: ScriptedServer({
          'GET /api/v1/auth/methods': (_) => methodsOn(),
        }),
        native: native,
      );
      await pumpPhone(
        tester,
        const LoginScreen(),
        providers: harness.providers,
      );
      await pumpFrames(tester);

      expect(native.returningAsked, 1);
      expect(harness.server.paths, isNot(contains('/api/v1/auth/provider')));
      expect(harness.auth.errorMessage, isNull);
      expect(harness.auth.status, AuthStatus.unauthenticated);
    });

    testWidgets('not asked when the server has Google off', (tester) async {
      final native = FakeNativeAccounts();
      final harness = await SignInHarness.create(
        server: ScriptedServer({
          'GET /api/v1/auth/methods': (_) => methodsOn(google: false),
        }),
        native: native,
      );
      await pumpPhone(
        tester,
        const LoginScreen(),
        providers: harness.providers,
      );
      await pumpFrames(tester);
      expect(native.returningAsked, 0);
    });
  });

  group('Google\'s and Apple\'s codes, as the reader is told them', () {
    test('Google', () {
      expect(
        googleFailureKind(
          GoogleSignInExceptionCode.unknownError,
          'No credential available: none',
        ),
        NativeSignInFailureKind.noAccount,
      );
      expect(
        googleFailureKind(
          GoogleSignInExceptionCode.clientConfigurationError,
          null,
        ),
        NativeSignInFailureKind.notConfigured,
      );
      expect(
        googleFailureKind(
          GoogleSignInExceptionCode.providerConfigurationError,
          'Credential Manager not supported. ',
        ),
        NativeSignInFailureKind.unsupported,
      );
      expect(
        googleFailureKind(
          GoogleSignInExceptionCode.providerConfigurationError,
          '[28444] Developer console is not set up correctly.',
        ),
        NativeSignInFailureKind.notConfigured,
      );
      expect(
        googleFailureKind(GoogleSignInExceptionCode.interrupted, null),
        NativeSignInFailureKind.interrupted,
      );
      expect(
        googleFailureKind(
          GoogleSignInExceptionCode.unknownError,
          'Error Domain=NSURLErrorDomain Code=-1009',
        ),
        NativeSignInFailureKind.offline,
      );
      expect(
        googleFailureKind(GoogleSignInExceptionCode.userMismatch, null),
        NativeSignInFailureKind.failed,
      );
    });

    // A Play build whose signing key Google does not know: the account is
    // chosen, then Android's credential manager says «cancelled» with
    // Google's own refusal inside. It was read as the person closing the
    // window, and the button did nothing (Rashad, 1.0.0 (11), 2026-12-09).
    test("Google's refusal said as a cancel is not the person closing it", () {
      expect(
        googleCancelHidesRefusal('activity is cancelled by the user.'),
        isFalse,
      );
      expect(googleCancelHidesRefusal('[16] Cancelled by user.'), isFalse);
      expect(googleCancelHidesRefusal(null), isFalse);
      for (final said in [
        '[16] Account reauth failed.',
        '[10] Developer error',
        '[28444] Developer console is not set up correctly.',
      ]) {
        expect(googleCancelHidesRefusal(said), isTrue, reason: said);
      }
      expect(
        googleFailureKind(
          GoogleSignInExceptionCode.canceled,
          '[16] Account reauth failed.',
        ),
        NativeSignInFailureKind.notConfigured,
      );
    });

    test('Apple', () {
      expect(
        appleFailureKind(AuthorizationErrorCode.invalidResponse),
        NativeSignInFailureKind.unreadable,
      );
      expect(
        appleFailureKind(AuthorizationErrorCode.notInteractive),
        NativeSignInFailureKind.interrupted,
      );
      expect(
        appleFailureKind(AuthorizationErrorCode.unknown),
        NativeSignInFailureKind.failed,
      );
    });

    testWidgets('each kind has its own sentence, and each offers another way', (
      tester,
    ) async {
      final said = <String>{};
      for (final kind in NativeSignInFailureKind.values) {
        for (final provider in ['google', 'apple']) {
          final harness = await _signIn(
            tester,
            on: TargetPlatform.iOS,
            answers: {provider: NativeSignInFailure(provider, kind, 'x')},
          );
          await tester.tap(find.byKey(ValueKey('sign-in-$provider')));
          await tester.pumpAndSettle();
          final message = harness.auth.errorMessage!;
          expect(message, isNot(contains('الخلل من عندنا')), reason: '$kind');
          expect(
            message.contains('برقم جوالك') || message.contains('بالبريد'),
            isTrue,
            reason: '$provider $kind: $message',
          );
          said.add(message);
        }
      }
      // Seven kinds by two brands, no two kinds said alike.
      expect(
        said.length,
        greaterThanOrEqualTo(NativeSignInFailureKind.values.length),
      );
      expect(aarastText.signInOr, 'أو');
    });
  });
}
