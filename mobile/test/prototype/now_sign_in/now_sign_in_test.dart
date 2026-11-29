// The sign-in screen (D139) at the phone sizes it is judged at: 390 points
// at the phone's own text size, and 320 points at text 1.3. The pictures
// before D139 are kept beside them in before/.
//   flutter test test/prototype/now_sign_in/now_sign_in_test.dart --update-goldens
@Tags(['golden'])
library;

import 'package:aarast_mobile/features/auth/screens/login_screen.dart';
import 'package:aarast_mobile/features/auth/widgets/account_methods_sheet.dart';
import 'package:aarast_mobile/features/auth/widgets/sign_in_alternatives.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/preview_fonts.dart';
import '../../support/sign_in_harness.dart';
import '../support/phone_frame.dart';

const _wide = PhoneSize(390, 844);

/// Google's mark is a picture, decoded in real time before it is drawn.
Future<void> _decodeMarks(WidgetTester tester) =>
    _decodeMarksIn(tester, find.byType(LoginScreen));

Future<void> _decodeMarksIn(WidgetTester tester, Finder within) async {
  final context = tester.element(within);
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

/// «حسابي» under the sheet: the sheet opens over it as it does in the app.
class _SheetHost extends StatelessWidget {
  const _SheetHost();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => showAccountMethods(context),
        child: const Text('open'),
      ),
    ),
  );
}

Future<void> _openSheet(WidgetTester tester) async {
  await _decodeMarksIn(tester, find.byType(_SheetHost));
  await tester.tap(find.text('open'));
  await pumpFrames(tester);
}

void main() {
  setUpAll(loadPreviewAppFonts);

  for (final (suffix, size, scale) in [
    ('390', _wide, 1.0),
    ('320_x13', PhoneSize.narrow, 1.3),
  ]) {
    testWidgets('s01 sign-in on Android $suffix', (tester) async {
      final harness = await SignInHarness.create(
        server: ScriptedServer({
          'GET /api/v1/auth/methods': (_) => methodsOn(),
        }),
      );
      await phoneShot(
        tester,
        's01_sign_in_$suffix',
        const LoginScreen(),
        size: size,
        textScale: scale,
        providers: harness.providers,
        fullPage: false,
        act: _decodeMarks,
      );
    });

    testWidgets('s02 expired $suffix', (tester) async {
      final harness = await SignInHarness.create(
        server: ScriptedServer({
          'GET /api/v1/auth/methods': (_) => methodsOn(),
        }),
        offline: true,
      );
      // Three changes kept from the expired session, as in before/.
      final sync = harness.sync!;
      for (var i = 0; i < 3; i++) {
        await sync.database.enqueueSync(
          entityType: 'task',
          operation: 'create',
          endpoint: '/api/v1/wedding-plans/plan-1/tasks',
          method: 'POST',
          payload: {'title': 'مهمة $i'},
          planId: 'plan-1',
        );
      }
      await sync.refreshStatus();
      await phoneShot(
        tester,
        's02_expired_$suffix',
        const LoginScreen(initialPhone: '777123456', sessionExpired: true),
        size: size,
        textScale: scale,
        providers: harness.providers,
        fullPage: false,
        act: _decodeMarks,
      );
    });

    // «حسابي ← طرق الدخول» of an account with its number and Google tied.
    testWidgets('s04 account methods $suffix', (tester) async {
      final harness = (await tester.runAsync(
        () => SignInHarness.create(
          server: ScriptedServer({
            'GET /api/v1/auth/methods': (_) => methodsOn(apple: false),
            'GET /api/v1/auth/methods/linked': (_) => (
              200,
              {
                'phone': '+967777123456',
                'google': true,
                'apple': false,
                'email': null,
              },
            ),
          }),
          signedIn: accountJson('user-1', phone: '+967777123456'),
        ),
      ))!;
      await phoneShot(
        tester,
        's04_account_methods_$suffix',
        const _SheetHost(),
        size: size,
        textScale: scale,
        providers: harness.providers,
        fullPage: false,
        act: _openSheet,
      );
    });

    // An account with Google only and a session older than ten minutes asks
    // for a number's code: the server asks first that the account be
    // confirmed as its holder's (D139), in the same sheet, without signing
    // out.
    testWidgets('s05 account confirm $suffix', (tester) async {
      final harness = (await tester.runAsync(
        () => SignInHarness.create(
          server: ScriptedServer({
            'GET /api/v1/auth/methods': (_) => methodsOn(apple: false),
            'GET /api/v1/auth/methods/linked': (_) => (
              200,
              {
                'phone': null,
                'google': true,
                'apple': false,
                'email': 'reem@gmail.com',
              },
            ),
            'POST /api/v1/auth/methods/phone/code': (_) =>
                (403, {'code': 'ACCOUNT_SIGN_IN_AGAIN', 'message': 'confirm'}),
          }),
          signedIn: accountJson('user-1'),
        ),
      ))!;
      await phoneShot(
        tester,
        's05_account_confirm_$suffix',
        const _SheetHost(),
        size: size,
        textScale: scale,
        providers: harness.providers,
        fullPage: false,
        act: (tester) async {
          await _openSheet(tester);
          final add = find.descendant(
            of: find.byKey(const ValueKey('account-method-phone')),
            matching: find.text('إضافة'),
          );
          await tester.tap(add);
          await pumpFrames(tester);
          await tester.enterText(
            find.byKey(const ValueKey('account-code-phone')),
            '777394068',
          );
          await tester.tap(find.byKey(const ValueKey('account-code-submit')));
          await pumpFrames(tester);
          expect(
            find.byKey(const ValueKey('account-confirm-step')),
            findsOneWidget,
          );
          await _decodeMarksIn(tester, find.byType(_SheetHost));
        },
      );
    });

    // Once the Apple membership is active (STORE_RELEASE.md): iOS shows the
    // two marks side by side.
    testWidgets('s03 sign-in on iOS with Apple $suffix', (tester) async {
      final harness = await SignInHarness.create(
        server: ScriptedServer({
          'GET /api/v1/auth/methods': (_) => methodsOn(),
        }),
        native: FakeNativeAccounts(on: TargetPlatform.iOS),
      );
      await phoneShot(
        tester,
        's03_sign_in_ios_$suffix',
        const LoginScreen(),
        size: size,
        textScale: scale,
        providers: harness.providers,
        fullPage: false,
        act: _decodeMarks,
      );
    });

    // «آخر دخول» on the way this phone last signed in with: Google's button
    // (the number, the first way in, takes no chip).
    for (final (scene, method) in [('s06', 'google')]) {
      testWidgets('$scene last used $method $suffix', (tester) async {
        final harness = await SignInHarness.create(
          server: ScriptedServer({
            'GET /api/v1/auth/methods': (_) => methodsOn(apple: false),
          }),
          preferences: {'aarast_sign_in_method': method},
        );
        await phoneShot(
          tester,
          '${scene}_last_used_${method}_$suffix',
          const LoginScreen(),
          size: size,
          textScale: scale,
          providers: harness.providers,
          fullPage: false,
          act: _decodeMarks,
        );
      });
    }
  }
}
