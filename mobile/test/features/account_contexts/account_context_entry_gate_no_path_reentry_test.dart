import 'dart:async';

import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/core/widgets/aarast_ui.dart';
import 'package:aarast_mobile/features/account_contexts/data/account_contexts_api.dart';
import 'package:aarast_mobile/features/account_contexts/models/account_context.dart';
import 'package:aarast_mobile/features/account_contexts/providers/account_context_controller.dart';
import 'package:aarast_mobile/features/account_contexts/widgets/account_context_entry_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account_context_test_data.dart';

// Owner's report, 2026-12-05: after signing in, the app showed the start
// screen («أهلًا بك، من أين نبدأ؟») instead of his path, and signing in again
// led back to it; only closing the app let him in. The account's paths were
// read once in the session; when that read found none, every later entry
// (the start screen's «تسجيل الدخول» comes straight back to the home entry)
// was decided from that same read, and nothing asked the server again until
// the app restarted.

void main() {
  Future<AccountContextController> readOnceAndFoundNoPath(
    _ScriptedGateway gateway,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final controller = AccountContextController(
      contextsApi: gateway,
      authStorage: AuthStorage(preferences),
      setActiveWeddingPlan: (_) async {},
    );
    addTearDown(controller.dispose);
    await controller.refresh(allowInitialSingleContext: true);
    expect(
      resolveAccountContextEntry(controller),
      AccountContextEntryState.noPaths,
    );
    return controller;
  }

  /// The server answers the read the entry asked for. The entry is taken
  /// down first: the plan it opens is the whole app (its shell and data),
  /// which this test does not build; what the read decided is read from the
  /// controller.
  Future<void> answerAway(
    WidgetTester tester,
    _ScriptedGateway gateway,
    List<AccountContext> contexts,
  ) async {
    await tester.pumpWidget(const SizedBox.shrink());
    gateway.answer(contexts);
    await tester.pump();
    await tester.pump();
  }

  Widget gate(AccountContextController controller) {
    return ChangeNotifierProvider<AccountContextController>.value(
      value: controller,
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const AccountContextEntryGate(),
      ),
    );
  }

  testWidgets(
    'entering the account again after a read that found no path asks the server again',
    (tester) async {
      final gateway = _ScriptedGateway();
      final controller = await readOnceAndFoundNoPath(gateway);
      expect(gateway.calls, 1);

      // The path exists on the server now; the person enters the account
      // again (the home entry opens anew).
      await tester.pumpWidget(gate(controller));
      await tester.pump();

      expect(gateway.calls, 2);
      expect(find.byType(AarastScreenLoading), findsOneWidget);

      await answerAway(tester, gateway, [
        accountContext(role: AccountContextRole.owner),
      ]);
      expect(controller.availableContexts, hasLength(1));
    },
  );

  // NEW-959: the read asked again is the account's first read with a path,
  // so its only plan opens by itself, as it does at sign-in; the chooser of
  // one plan was shown instead.
  testWidgets(
    'the only plan found by the read asked again opens by itself',
    (tester) async {
      final gateway = _ScriptedGateway();
      final controller = await readOnceAndFoundNoPath(gateway);

      await tester.pumpWidget(gate(controller));
      await tester.pump();
      expect(gateway.calls, 2);
      await answerAway(tester, gateway, [
        accountContext(role: AccountContextRole.owner),
      ]);

      expect(controller.selectedContext?.role, AccountContextRole.owner);
      expect(
        resolveAccountContextEntry(controller),
        AccountContextEntryState.planDashboard,
      );
    },
  );

  testWidgets(
    'an entry while the first read is on its way reads nothing more',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final gateway = _ScriptedGateway(holdFirst: true);
      final controller = AccountContextController(
        contextsApi: gateway,
        authStorage: AuthStorage(preferences),
        setActiveWeddingPlan: (_) async {},
      );
      addTearDown(controller.dispose);
      unawaited(controller.refresh(allowInitialSingleContext: true));

      await tester.pumpWidget(gate(controller));
      await tester.pump();

      expect(gateway.calls, 1);
      expect(find.byType(AarastScreenLoading), findsOneWidget);
    },
  );
}

/// The first read answers [] (or waits, with [holdFirst]); every later read
/// waits for [answer].
class _ScriptedGateway implements AccountContextsGateway {
  _ScriptedGateway({this.holdFirst = false});

  final bool holdFirst;
  final _later = Completer<List<AccountContext>>();
  int calls = 0;

  void answer(List<AccountContext> contexts) => _later.complete(contexts);

  @override
  Future<List<AccountContext>> listContexts() async {
    calls += 1;
    if (calls == 1 && !holdFirst) return const [];
    return _later.future;
  }

  @override
  Future<AccountContext> validateContext(String contextKey) =>
      Completer<AccountContext>().future;
}
