import 'package:aarast_mobile/features/auth/providers/auth_controller.dart';
import 'package:aarast_mobile/features/auth/widgets/account_methods_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/preview_fonts.dart';
import '../../support/sign_in_harness.dart';

// D139 (5): «حسابي ← طرق الدخول». The account's ways in, tied and untied
// here; with a number on the account every change first takes a WhatsApp
// code to it, and the last way in is never untied.

const _phone = '+967777123456';

Future<SignInHarness> _open(
  WidgetTester tester, {
  required Map<String, dynamic> linked,
  String? accountPhone = _phone,
  Map<String, ServerAnswer Function(Map<String, dynamic>)> routes = const {},
}) async {
  // The session's restore reads the server before any frame: real time.
  final harness = (await tester.runAsync(
    () => SignInHarness.create(
      server: ScriptedServer({
        'GET /api/v1/auth/methods': (_) => methodsOn(),
        'GET /api/v1/auth/methods/linked': (_) => (200, linked),
        'POST /api/v1/auth/methods/proof/code': (_) => (
          200,
          {
            'phone': _phone,
            'purpose': 'ACCOUNT_METHOD',
            'deliveryStatus': 'DELIVERED',
            'expiresAt': '2027-01-01T00:00:00.000Z',
          },
        ),
        ...routes,
      }),
      signedIn: accountJson('user-1', phone: accountPhone),
    ),
  ))!;
  expect(harness.auth.status, AuthStatus.authenticated);
  await pumpPhone(
    tester,
    Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => showAccountMethods(context),
            child: const Text('open'),
          ),
        ),
      ),
    ),
    providers: harness.providers,
  );
  await tester.tap(find.text('open'));
  await pumpFrames(tester);
  return harness;
}

Future<void> _tapIn(WidgetTester tester, String row, String action) async {
  final target = find.descendant(
    of: find.byKey(ValueKey('account-method-$row')),
    matching: find.text(action),
  );
  await tester.ensureVisible(target);
  await tester.tap(target);
  await pumpFrames(tester);
}

Future<void> _proveWithCode(WidgetTester tester) async {
  expect(find.text('رمز إلى رقمك'), findsOneWidget);
  await tester.tap(find.byKey(const ValueKey('account-code-submit')));
  await pumpFrames(tester);
  await tester.enterText(
    find.byKey(const ValueKey('account-code-field')),
    '654321',
  );
  await tester.tap(find.byKey(const ValueKey('account-code-submit')));
  await pumpFrames(tester);
}

void main() {
  setUpAll(loadPreviewAppFonts);

  testWidgets('lists what is tied, and offers only what can be tied here', (
    tester,
  ) async {
    await _open(
      tester,
      linked: {
        'phone': _phone,
        'google': false,
        'apple': false,
        'email': 'r@m.test',
      },
    );

    expect(find.text('طرق الدخول'), findsOneWidget);
    expect(find.byKey(const ValueKey('account-method-phone')), findsOneWidget);
    expect(find.byKey(const ValueKey('account-method-google')), findsOneWidget);
    // Android: Apple cannot be tied here, and is not shown greyed out.
    expect(find.byKey(const ValueKey('account-method-apple')), findsNothing);
    expect(find.text('r@m.test'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tying Google with a number first takes the code to it', (
    tester,
  ) async {
    final harness = await _open(
      tester,
      linked: {'phone': _phone, 'google': false, 'apple': false, 'email': null},
      routes: {
        'POST /api/v1/auth/methods/provider': (_) => (200, {'linked': true}),
      },
    );

    await _tapIn(tester, 'google', 'ربط');
    await _proveWithCode(tester);

    final sent = harness.server.last('/api/v1/auth/methods/provider')!;
    expect(sent.body['provider'], 'google');
    expect(sent.body['phoneCode'], '654321');
    expect(harness.server.paths, contains('/api/v1/auth/methods/proof/code'));
    // D139: the code to the account's own number is the whole proof; no
    // confirmation step.
    expect(
      harness.server.paths,
      isNot(contains('/api/v1/auth/methods/confirm')),
    );
    expect(find.byKey(const ValueKey('account-confirm-step')), findsNothing);
    expect(find.text('رُبطت طريقة الدخول بحسابك.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an account without a number ties Google without a code', (
    tester,
  ) async {
    final harness = await _open(
      tester,
      accountPhone: null,
      linked: {
        'phone': null,
        'google': false,
        'apple': false,
        'email': 'r@m.test',
      },
      routes: {
        'POST /api/v1/auth/methods/provider': (_) => (200, {'linked': true}),
      },
    );

    await _tapIn(tester, 'google', 'ربط');

    final sent = harness.server.last('/api/v1/auth/methods/provider')!;
    expect(sent.body.containsKey('phoneCode'), isFalse);
    expect(
      harness.server.paths,
      isNot(contains('/api/v1/auth/methods/proof/code')),
    );
  });

  testWidgets('untying asks, says what it does, then takes the code', (
    tester,
  ) async {
    final harness = await _open(
      tester,
      linked: {'phone': _phone, 'google': true, 'apple': false, 'email': null},
      routes: {
        'POST /api/v1/auth/methods/remove': (_) => (200, {'removed': true}),
      },
    );

    await _tapIn(tester, 'google', 'فكّ');
    expect(find.text('فكّ Google من حسابك؟'), findsOneWidget);
    expect(find.textContaining('يخرج حسابك من الأجهزة الأخرى'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('account-method-unlink-confirm')),
    );
    await pumpFrames(tester);
    await _proveWithCode(tester);

    expect(harness.server.last('/api/v1/auth/methods/remove')!.body, {
      'method': 'google',
      'phoneCode': '654321',
    });
    expect(find.textContaining('فُكّت طريقة الدخول'), findsOneWidget);
  });

  testWidgets('the last way in is refused with why, not untied', (
    tester,
  ) async {
    await _open(
      tester,
      accountPhone: null,
      linked: {'phone': null, 'google': true, 'apple': false, 'email': null},
      routes: {
        'POST /api/v1/auth/methods/remove': (_) =>
            (409, {'code': 'ACCOUNT_LAST_METHOD', 'message': 'last'}),
      },
    );

    await _tapIn(tester, 'google', 'فكّ');
    await tester.tap(
      find.byKey(const ValueKey('account-method-unlink-confirm')),
    );
    await pumpFrames(tester);

    expect(
      find.text(
        'هذه آخر طريقة تدخل بها حسابك، فلا تُفكّ. اربط طريقة أخرى أولًا.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('account-method-google')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a first number that is another account\'s says so', (
    tester,
  ) async {
    final harness = await _open(
      tester,
      accountPhone: null,
      linked: {'phone': null, 'google': true, 'apple': false, 'email': null},
      routes: {
        'POST /api/v1/auth/methods/phone/code': (_) =>
            (409, {'code': 'PHONE_IN_USE', 'message': 'in use'}),
      },
    );

    await _tapIn(tester, 'phone', 'إضافة');
    expect(find.text('إضافة رقم الجوال'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('account-code-phone')),
      '777394068',
    );
    await tester.tap(find.byKey(const ValueKey('account-code-submit')));
    await pumpFrames(tester);

    expect(
      find.text('هذا الرقم لحساب آخر. خطتك هناك؟ ادخل به.'),
      findsOneWidget,
    );
    expect(harness.auth.user?.phone, isNull);
    expect(tester.takeException(), isNull);
  });

  group('«تأكيد الحساب» (ACCOUNT_SIGN_IN_AGAIN)', () {
    /// An account without a number, its session old: the first request for
    /// a number's code is refused until the account is confirmed.
    Map<String, ServerAnswer Function(Map<String, dynamic>)> oldSession({
      required ServerAnswer Function(Map<String, dynamic>) confirm,
    }) {
      var codeRequests = 0;
      return {
        'POST /api/v1/auth/methods/phone/code': (_) {
          codeRequests += 1;
          return codeRequests == 1
              ? (403, {'code': 'ACCOUNT_SIGN_IN_AGAIN', 'message': 'confirm'})
              : (
                  200,
                  {
                    'phone': '+967777394068',
                    'purpose': 'VERIFY_PHONE',
                    'deliveryStatus': 'DELIVERED',
                    'expiresAt': '2027-01-01T00:00:00.000Z',
                  },
                );
        },
        'POST /api/v1/auth/methods/confirm': confirm,
        'POST /api/v1/auth/email/code': (_) =>
            (200, {'deliveryStatus': 'ACCEPTED'}),
      };
    }

    Future<void> askForCode(WidgetTester tester) async {
      await _tapIn(tester, 'phone', 'إضافة');
      await tester.enterText(
        find.byKey(const ValueKey('account-code-phone')),
        '777394068',
      );
      await tester.tap(find.byKey(const ValueKey('account-code-submit')));
      await pumpFrames(tester);
    }

    testWidgets('a different Google is refused, and nothing changes', (
      tester,
    ) async {
      final harness = await _open(
        tester,
        accountPhone: null,
        linked: {
          'phone': null,
          'google': true,
          'apple': false,
          'email': 'r@m.test',
        },
        routes: oldSession(
          confirm: (_) => (
            403,
            {'code': 'ACCOUNT_CONFIRM_MISMATCH', 'message': 'mismatch'},
          ),
        ),
      );
      final token = await harness.storage.readAccessToken();

      await askForCode(tester);
      expect(
        find.byKey(const ValueKey('account-confirm-step')),
        findsOneWidget,
      );
      expect(find.textContaining('اخرج'), findsNothing);
      // One way back: the step's own; the sheet's waits with the form.
      expect(find.text('رجوع'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('account-confirm-google')));
      await pumpFrames(tester);

      expect(
        find.text(
          'هذا ليس الحساب المربوط بحسابك في اعّرست. اختر الحساب نفسه، أو '
          'طريقة أخرى.',
        ),
        findsOneWidget,
      );
      // Not sent again, nothing tied, the session as it was.
      expect(
        harness.server.paths.where(
          (path) => path == '/api/v1/auth/methods/phone/code',
        ),
        hasLength(1),
      );
      expect(
        find.byKey(const ValueKey('account-confirm-step')),
        findsOneWidget,
      );
      expect(harness.auth.status, AuthStatus.authenticated);
      expect(await harness.storage.readAccessToken(), token);
      expect(harness.server.paths, isNot(contains('/api/v1/auth/logout')));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a code to the account\'s email confirms it, then the same '
        'number is sent again', (tester) async {
      final harness = await _open(
        tester,
        accountPhone: null,
        linked: {
          'phone': null,
          'google': false,
          'apple': false,
          'email': 'r@m.test',
        },
        routes: oldSession(confirm: (_) => (200, {'confirmed': true})),
      );
      final token = await harness.storage.readAccessToken();

      await askForCode(tester);
      await tester.tap(find.byKey(const ValueKey('account-confirm-by-email')));
      await pumpFrames(tester);
      // The code goes to the account's own email, which is not typed.
      await tester.tap(find.byKey(const ValueKey('account-code-submit')));
      await pumpFrames(tester);
      expect(harness.server.last('/api/v1/auth/email/code')!.body, {
        'email': 'r@m.test',
      });
      await tester.enterText(
        find.byKey(const ValueKey('account-code-field')),
        '112233',
      );
      await tester.tap(find.byKey(const ValueKey('account-code-submit')));
      await pumpFrames(tester);

      expect(harness.server.last('/api/v1/auth/methods/confirm')!.body, {
        'email': 'r@m.test',
        'code': '112233',
      });
      // The same number, sent again by itself; the code's field is next.
      final requests = harness.server.sent
          .where((r) => r.path == '/api/v1/auth/methods/phone/code')
          .toList();
      expect(requests, hasLength(2));
      expect(requests.last.body, requests.first.body);
      expect(find.byKey(const ValueKey('account-confirm-step')), findsNothing);
      expect(find.byKey(const ValueKey('account-code-field')), findsOneWidget);
      expect(await harness.storage.readAccessToken(), token);
      expect(tester.takeException(), isNull);
    });
  });
}
