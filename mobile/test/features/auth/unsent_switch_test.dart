import 'package:aarast_mobile/core/offline/offline_sync_service.dart';
import 'package:aarast_mobile/features/auth/providers/auth_controller.dart';
import 'package:aarast_mobile/features/auth/screens/login_screen.dart';
import 'package:aarast_mobile/features/auth/widgets/unsent_switch_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/preview_fonts.dart';
import '../../support/sign_in_harness.dart';

// D139 (6): a sign-in into another account would wipe the changes this phone
// holds for the previous one (`ensureCacheOwner` keeps one account's data
// from the next). The person is asked, after the server answered and before
// anything is saved, and may go back. The real offline store and the real
// repository; only the server and Google's window are stand-ins.

Future<SignInHarness> _phoneWithUnsent(WidgetTester tester) async {
  final harness = await SignInHarness.create(
    server: ScriptedServer({
      'GET /api/v1/auth/methods': (_) => methodsOn(),
      'POST /api/v1/auth/provider': (_) => sessionFor('user-b'),
      'POST /api/v1/auth/logout': (_) => (200, {'revoked': 1}),
    }),
    offline: true,
  );
  final sync = harness.sync!;
  // The previous account's session expired (C58): its two changes stay,
  // with the account they belong to.
  await sync.ensureCacheOwner('user-a');
  for (final title in ['الحناء', 'القاعة']) {
    await sync.database.enqueueSync(
      entityType: 'task',
      operation: 'create',
      endpoint: '/api/v1/wedding-plans/plan-a/tasks',
      method: 'POST',
      payload: {'title': title},
      planId: 'plan-a',
    );
  }
  await sync.clearLocalData(keepUnsentChanges: true);
  expect(await sync.database.pendingSyncCount(), 2);
  await pumpPhone(tester, const LoginScreen(), providers: harness.providers);
  // As the app root does (AarastAuthFlowRedirector).
  final context = tester.element(find.byType(LoginScreen));
  harness.auth.unsentChangesPrompt = (unsent) =>
      askBeforeDroppingUnsent(context, unsent);
  return harness;
}

/// The Google mark turns its spinner while the question waits, so frames
/// are pumped rather than settled.
Future<void> _tapGoogle(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('sign-in-google')));
  await pumpFrames(tester);
}

void main() {
  setUpAll(loadPreviewAppFonts);

  testWidgets('going back keeps the changes and saves no session', (
    tester,
  ) async {
    final harness = await _phoneWithUnsent(tester);
    await _tapGoogle(tester);

    expect(find.text('تدخل بحساب آخر؟'), findsOneWidget);
    expect(
      find.textContaining(
        'على هذا الجوال تغييران للحساب السابق لم يُرسلا بعد.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('unsent-switch-back')));
    await pumpFrames(tester);

    expect(harness.auth.status, AuthStatus.unauthenticated);
    expect(harness.auth.errorMessage, isNull);
    expect(await harness.storage.readAccessToken(), isNull);
    expect(await harness.sync!.database.pendingSyncCount(), 2);
    // The session the server opened is closed there too.
    expect(harness.server.paths, contains('/api/v1/auth/logout'));
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('going on signs in and wipes them, as the question said', (
    tester,
  ) async {
    final harness = await _phoneWithUnsent(tester);
    await _tapGoogle(tester);

    await tester.tap(find.byKey(const ValueKey('unsent-switch-confirm')));
    await pumpFrames(tester);

    expect(harness.auth.status, AuthStatus.authenticated);
    expect(harness.auth.user?.id, 'user-b');
    expect(await harness.sync!.database.pendingSyncCount(), 0);
    expect(harness.server.paths, isNot(contains('/api/v1/auth/logout')));
  });

  testWidgets('the same account is not asked: its changes are sent', (
    tester,
  ) async {
    final harness = await SignInHarness.create(
      server: ScriptedServer({
        'GET /api/v1/auth/methods': (_) => methodsOn(),
        'POST /api/v1/auth/provider': (_) => sessionFor('user-a'),
      }),
      offline: true,
    );
    final sync = harness.sync!;
    await sync.ensureCacheOwner('user-a');
    await sync.database.enqueueSync(
      entityType: 'task',
      operation: 'create',
      endpoint: '/api/v1/wedding-plans/plan-a/tasks',
      method: 'POST',
      payload: {'title': 'الحناء'},
      planId: 'plan-a',
    );
    await sync.clearLocalData(keepUnsentChanges: true);
    var asked = 0;
    harness.auth.unsentChangesPrompt = (_) async {
      asked += 1;
      return false;
    };
    await pumpPhone(tester, const LoginScreen(), providers: harness.providers);

    await _tapGoogle(tester);

    expect(asked, 0);
    expect(harness.auth.user?.id, 'user-a');
    expect(await sync.unsentLostBySigningInAs('user-a'), 0);
  });

  testWidgets('with no one to ask, nothing is wiped', (tester) async {
    final harness = await _phoneWithUnsent(tester);
    harness.auth.unsentChangesPrompt = null;

    await _tapGoogle(tester);

    expect(harness.auth.status, AuthStatus.unauthenticated);
    expect(await harness.sync!.database.pendingSyncCount(), 2);
  });

  test('the count names the waiting and the refused alike', () async {
    final harness = await SignInHarness.create(
      server: ScriptedServer({}),
      offline: true,
    );
    final OfflineSyncService sync = harness.sync!;
    expect(await sync.unsentLostBySigningInAs('user-b'), 0);
    await sync.ensureCacheOwner('user-a');
    await sync.database.enqueueSync(
      entityType: 'task',
      operation: 'create',
      endpoint: '/x',
      method: 'POST',
      payload: const {},
      planId: 'plan-a',
    );
    expect(await sync.unsentLostBySigningInAs('user-b'), 1);
    expect(await sync.unsentLostBySigningInAs('user-a'), 0);
  });
}
