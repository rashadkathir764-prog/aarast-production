import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart'
    show JourneyProfile, JourneyProfileScope, JourneyTag;
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/features/account_contexts/data/account_contexts_api.dart';
import 'package:aarast_mobile/features/account_contexts/models/account_context.dart';
import 'package:aarast_mobile/features/account_contexts/providers/account_context_controller.dart';
import 'package:aarast_mobile/features/account_contexts/screens/account_context_selection_screen.dart';
import 'package:aarast_mobile/features/more/widgets/participant_account_sections.dart';
import 'package:aarast_mobile/features/wedding_plans/data/wedding_plans_api.dart';
import 'package:aarast_mobile/features/wedding_plans/models/wedding_plan.dart';
import 'package:aarast_mobile/features/wedding_plans/providers/wedding_plans_provider.dart';
import 'package:aarast_mobile/features/wedding_plans/screens/my_wedding_plans_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account_context_test_data.dart';

// NEW-963 (the walk of every role, 2026-12-05): one membership was named
// differently at each entry. The groom in سلمى's plan read «مشارك» on the
// path choice, «أنت مشارك» in «خططك», «أنت شريك» on his home and «شريك» in
// «حسابي»; the father read «أنت تشاهد فقط» on his home and «مشارك» on the
// path choice. A membership has one name, from its path, read by every
// entry: the member's exact role the server keeps («شريك», «مساعد», «من
// الأهل», «تشاهد فقط»); from an older server that sends no role, «مشارك» to
// whoever changes something in the plan and «تشاهد فقط» to whoever only
// follows it (the participant's home reads the same name; see
// test/features/shell/participant_shell_test.dart).

/// A participant's path in «عرس محمد» with the member [role] the server
/// keeps (none: an older server): with the tasks and guests rights, or
/// following only ([follows]), each right off.
AccountContext _membership({required bool follows, String? role}) {
  final json = accountContextJson(
    role: AccountContextRole.contributor,
    planId: 'plan-mohammed',
    displayName: 'عرس محمد',
  );
  final permissions = Map<String, dynamic>.from(json['permissions'] as Map);
  if (follows) {
    permissions
      ..['canManageTasks'] = false
      ..['canManageGuests'] = false;
  }
  return AccountContext.fromJson({
    ...json,
    'permissions': permissions,
    'memberRole': ?role,
  });
}

const _key = 'plan:plan-mohammed:contributor';

/// The names the entries give [path] read by [reader]: the path choice's
/// tag, «خططك»'s tag and line, and «حسابي»'s tag.
Future<List<String>> _namesAtEveryEntry(
  WidgetTester tester,
  AccountContext path, {
  JourneyProfile reader = JourneyProfile.groom,
}) async {
  final own = accountContext(
    role: AccountContextRole.owner,
    planId: 'plan-saleh',
    displayName: 'عرس صالح',
  );
  final controller = await _controller([path, own]);
  Widget app(Widget home) => MaterialApp(
    theme: AppTheme.light(),
    // As the app root does: who reads, above the routes.
    builder: (context, child) =>
        JourneyProfileScope(profile: reader, child: child!),
    home: home,
  );

  // q04, the path choice.
  await tester.pumpWidget(
    ChangeNotifierProvider<AccountContextController>.value(
      value: controller,
      child: app(const AccountContextSelectionScreen()),
    ),
  );
  await tester.pumpAndSettle();
  final choice = find.byKey(const ValueKey('account-path-option-$_key'));
  final choiceTag = _tagIn(tester, choice);

  // w11, «خططك» (the sheet over «حسابي» lists the same cards).
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<WeddingPlansProvider>.value(
          value: _NoOwnPlans(ApiClient(tokenProvider: () async => null)),
        ),
        ChangeNotifierProvider<AccountContextController>.value(
          value: controller,
        ),
      ],
      child: app(const MyWeddingPlansScreen()),
    ),
  );
  await tester.pumpAndSettle();
  final switcher = find.byKey(const ValueKey('plan-switcher-$_key'));
  final switcherTag = _tagIn(tester, switcher);
  // The card's words under the plan's name, the tag and the avatar's letter
  // aside: its line.
  final switcherLine = tester
      .widgetList<Text>(
        find.descendant(of: switcher, matching: find.byType(Text)),
      )
      .map((text) => text.data ?? '')
      .where(
        (data) =>
            data.characters.length > 1 &&
            data != 'عرس محمد' &&
            data != switcherTag,
      )
      .single;

  // q10, «حسابي» of the participant, the path open.
  await controller.select(path.contextKey);
  await tester.pumpWidget(
    ChangeNotifierProvider<AccountContextController>.value(
      value: controller,
      child: app(
        Scaffold(
          body: SingleChildScrollView(
            child: ParticipantAccountSections(current: path),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final accountTag = _tagIn(
    tester,
    find.byKey(const ValueKey('participant-plan-$_key')),
  );
  return [choiceTag, switcherTag, switcherLine, accountTag];
}

String _tagIn(WidgetTester tester, Finder card) => tester
    .widget<JourneyTag>(
      find.descendant(of: card, matching: find.byType(JourneyTag)),
    )
    .label;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('NEW-963 the member is named by the exact role the server '
      'keeps, at every entry', (tester) async {
    final woman = JourneyProfile.groom.readBy(feminine: true);
    expect(
      await _namesAtEveryEntry(
        tester,
        _membership(follows: false, role: 'GROOM'),
      ),
      ['شريك', 'شريك', 'أنت شريك', 'شريك'],
    );
    expect(
      await _namesAtEveryEntry(
        tester,
        _membership(follows: false, role: 'BRIDE'),
        reader: woman,
      ),
      ['شريكة', 'شريكة', 'أنتِ شريكة', 'شريكة'],
    );
    expect(
      await _namesAtEveryEntry(
        tester,
        _membership(follows: false, role: 'HELPER'),
        reader: woman,
      ),
      ['مساعدة', 'مساعدة', 'أنتِ مساعدة', 'مساعدة'],
    );
    // The role, not the rights: a family member who only follows is still
    // «من الأهل».
    expect(
      await _namesAtEveryEntry(
        tester,
        _membership(follows: true, role: 'FAMILY'),
      ),
      ['من الأهل', 'من الأهل', 'أنت من الأهل', 'من الأهل'],
    );
    expect(
      await _namesAtEveryEntry(
        tester,
        _membership(follows: true, role: 'VIEWER'),
        reader: woman,
      ),
      ['تشاهدين فقط', 'تشاهدين فقط', 'أنتِ تشاهدين فقط', 'تشاهدين فقط'],
    );
  });

  testWidgets('NEW-963 from an older server without the role, a participant '
      'who changes something is «مشارك» at every entry', (tester) async {
    expect(await _namesAtEveryEntry(tester, _membership(follows: false)), [
      'مشارك',
      'مشارك',
      'أنت مشارك',
      'مشارك',
    ]);
  });

  testWidgets('NEW-963 from an older server without the role, a participant '
      'who only follows is «تشاهد فقط» at every entry, said to a woman as a '
      'woman', (tester) async {
    expect(await _namesAtEveryEntry(tester, _membership(follows: true)), [
      'تشاهد فقط',
      'تشاهد فقط',
      'أنت تشاهد فقط',
      'تشاهد فقط',
    ]);
    expect(
      await _namesAtEveryEntry(
        tester,
        _membership(follows: true),
        reader: JourneyProfile.groom.readBy(feminine: true),
      ),
      ['تشاهدين فقط', 'تشاهدين فقط', 'أنتِ تشاهدين فقط', 'تشاهدين فقط'],
    );
  });
}

Future<AccountContextController> _controller(
  List<AccountContext> contexts,
) async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final controller = AccountContextController(
    contextsApi: _StaticGateway(contexts),
    authStorage: AuthStorage(preferences),
    setActiveWeddingPlan: (_) async {},
  );
  await controller.refresh();
  return controller;
}

class _StaticGateway implements AccountContextsGateway {
  const _StaticGateway(this.contexts);

  final List<AccountContext> contexts;

  @override
  Future<List<AccountContext>> listContexts() async => contexts;

  @override
  Future<AccountContext> validateContext(String contextKey) async =>
      contexts.firstWhere((context) => context.contextKey == contextKey);
}

class _NoOwnPlans extends WeddingPlansProvider {
  _NoOwnPlans(ApiClient apiClient) : super(WeddingPlansApi(apiClient));

  @override
  List<WeddingPlan> get plans => const [];

  @override
  bool get isLoading => false;

  @override
  String? get errorMessage => null;

  @override
  Future<void> loadMyWeddingPlans() async {}
}
