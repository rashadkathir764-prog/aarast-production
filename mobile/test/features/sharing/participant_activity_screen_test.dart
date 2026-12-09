import 'package:aarast_mobile/core/experience_v3/aarast_journey.dart'
    show JourneyAvatar;
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/features/sharing/data/sharing_api.dart';
import 'package:aarast_mobile/features/sharing/models/contribution_history.dart';
import 'package:aarast_mobile/features/sharing/models/plan_access_permissions.dart';
import 'package:aarast_mobile/features/sharing/models/shared_member.dart';
import 'package:aarast_mobile/features/sharing/providers/contribution_history_provider.dart';
import 'package:aarast_mobile/features/sharing/providers/sharing_provider.dart';
import 'package:aarast_mobile/features/sharing/screens/contribution_history_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

// x20 «وش سوّى المشاركين».

void main() {
  testWidgets(
    'the owner sees every participant\'s rows by name, newest first',
    (tester) async {
      final api = _Api(owner: true);
      await _pump(tester, api);

      expect(find.text('ما فعله المشاركون'), findsOneWidget);
      expect(find.text('كل ما فعله المشاركون في خطتك'), findsOneWidget);
      // One request per participant, asked by id.
      expect(api.requests.map((r) => r.contributorUserId).toSet(), {
        'user-saleh',
        'user-father',
      });
      expect(find.textContaining('أنجز «استلم البدلة»'), findsOneWidget);
      expect(find.textContaining('أضاف الضيف آل السقاف'), findsOneWidget);
      // The owner's actions are not recorded, so no «أنت» row.
      expect(find.textContaining('أنت'), findsNothing);
      expect(find.textContaining('انضمت للخطة'), findsNothing);
      final saleh = tester.getTopLeft(find.textContaining('استلم البدلة'));
      final father = tester.getTopLeft(find.textContaining('آل السقاف'));
      expect(saleh.dy, lessThan(father.dy), reason: 'newer row first');
    },
  );

  // UX-002: the server pages by when a row was recorded; a row recorded
  // late (an action done offline, synced weeks after) came first under its
  // old day, above the days after it. The days read newest first.
  testWidgets('a row recorded late sits under its own day, newest day first', (
    tester,
  ) async {
    final api = _Api(owner: true, syncedLate: true);
    await _pump(tester, api);

    final november = tester.getTopLeft(find.text('19 نوفمبر'));
    final september = tester.getTopLeft(find.text('20 سبتمبر'));
    expect(november.dy, lessThan(september.dy), reason: 'newest day first');
    final late = tester.getTopLeft(find.textContaining('حدد موعد العرس'));
    expect(late.dy, greaterThan(september.dy), reason: 'under its own day');
  });

  testWidgets('a filter asks the server for that section only', (tester) async {
    final api = _Api(owner: true);
    await _pump(tester, api);
    api.requests.clear();

    await tester.tap(find.text('المال'));
    await tester.pumpAndSettle();

    expect(api.requests, isNotEmpty);
    expect(api.requests.every((r) => r.section == 'MONEY'), isTrue);
  });

  testWidgets('a participant reads only their own history', (tester) async {
    final api = _Api(owner: false);
    await _pump(tester, api);

    expect(find.text('ما سجّلته'), findsOneWidget);
    expect(api.membersCalls, 0);
    expect(api.requests.single.contributorUserId, isNull);
    expect(find.textContaining('أنجزت'), findsWidgets);
    // RA-MO-279: a reader without the money has no «المال» filter (the
    // server shows them no money in the history).
    expect(find.byKey(const ValueKey('history-filter-MONEY')), findsNothing);
    expect(find.byKey(const ValueKey('history-filter-TASKS')), findsOneWidget);
  });

  test('«أخفِ المبالغ» hides the amount in an activity row', () {
    final payment = _event(
      'p1',
      section: 'MONEY',
      entityType: 'COST_PAYMENT',
      action: 'PAYMENT_RECORDED',
      snapshot: {'title': 'الغداء', 'amount': 200000, 'currency': 'YER'},
    );
    final line = activityLine(payment, self: false, shownAmount: (_) => '••••');
    expect(line, startsWith('سجّل دفعة الغداء'));
    expect(line, contains('••••'));
    expect(line, isNot(contains('200')));
  });

  test('rows read like the design and never say «أقساط»', () {
    final payment = _event(
      'p1',
      section: 'MONEY',
      entityType: 'COST_PAYMENT',
      action: 'PAYMENT_RECORDED',
      snapshot: {'title': 'الغداء', 'amount': 200000, 'currency': 'YER'},
    );
    final line = activityLine(payment, self: false);
    expect(line, startsWith('سجّل دفعة الغداء'));
    expect(line, contains('200,000'));
    final schedule = _event(
      's1',
      section: 'MONEY',
      entityType: 'PAYMENT_SCHEDULE',
      action: 'CREATED',
      snapshot: {'title': 'القاعة'},
    );
    expect(activityLine(schedule, self: false), isNot(contains('أقساط')));
    expect(activityLine(schedule, self: true), startsWith('أضفت'));
  });

  // UX critique: «العروسة سجّل دفعة دفعة التصوير».
  test('a woman\'s row speaks of her, and a titled payment is said once', () {
    final payment = _event(
      'p2',
      section: 'MONEY',
      entityType: 'COST_PAYMENT',
      action: 'PAYMENT_RECORDED',
      snapshot: {'title': 'دفعة التصوير', 'amount': 50000, 'currency': 'YER'},
    );
    final hers = activityLine(payment, self: false, feminine: true);
    expect(hers, startsWith('سجّلت دفعة التصوير'));
    expect(hers, isNot(contains('دفعة دفعة')));
    final his = activityLine(payment, self: false);
    expect(his, startsWith('سجّل دفعة التصوير'));
    final added = _event(
      't2',
      section: 'TASKS',
      entityType: 'TASK',
      action: 'CREATED',
      snapshot: {'title': 'احجز القاعة'},
    );
    expect(
      activityLine(added, self: false, feminine: true),
      'أضافت مهمة «احجز القاعة»',
    );
  });

  test('a task taken on is «صار عليه», in the doer\'s form', () {
    final assigned = _event(
      'a1',
      section: 'TASKS',
      entityType: 'TASK',
      action: 'ASSIGNED',
      snapshot: {'title': 'استلم البدلة'},
    );
    expect(activityLine(assigned, self: false), 'أُسندت إليه «استلم البدلة»');
    expect(
      activityLine(assigned, self: false, feminine: true),
      'أُسندت إليها «استلم البدلة»',
    );
    expect(activityLine(assigned, self: true), 'أُسندت إليك «استلم البدلة»');
  });

  // Changed on purpose (NEW-993): the log reads the app's one set of hour
  // words, the provider's and the reminders'; it read «12:00 الليل».
  test('the hour is said in the app\'s one set of words', () {
    expect(historyClock(DateTime(2026, 8, 2, 10, 20)), '10:20 صباحًا');
    expect(historyClock(DateTime(2026, 8, 2, 16)), '4 عصرًا');
    expect(historyClock(DateTime(2026, 8, 2, 19, 45)), '7:45 مساءً');
    expect(historyClock(DateTime(2026, 8, 2)), 'منتصف الليل');
    expect(historyClock(DateTime(2026, 8, 2, 1, 15)), '1:15 ليلًا');
  });

  testWidgets('a partner bride\'s rows read in the feminine', (tester) async {
    final api = _Api(owner: true, partnerBride: true);
    await _pump(tester, api);

    expect(find.textContaining('أنجزت «استلم البدلة»'), findsOneWidget);
  });

  // Q-67 (أ, D127): only the partner bride was known to be a woman, so the
  // history said «خلّص» of a mother or a sister. The member's own gender,
  // as the owner said it, is how every participant is spoken of.
  testWidgets('Q-67: any member the owner said is a woman reads in the '
      'feminine', (tester) async {
    final api = _Api(owner: true, salehGender: ParticipantGender.female);
    await _pump(tester, api);

    expect(find.textContaining('أنجزت «استلم البدلة»'), findsOneWidget);
  });

  testWidgets('Q-67: a man said so reads in the masculine, a partner too', (
    tester,
  ) async {
    final api = _Api(
      owner: true,
      partnerBride: true,
      salehGender: ParticipantGender.male,
    );
    await _pump(tester, api);

    expect(find.textContaining('أنجز «استلم البدلة»'), findsOneWidget);
  });

  testWidgets('the reader\'s own rows carry no repeated letter', (
    tester,
  ) async {
    final api = _Api(owner: false);
    await _pump(tester, api);

    expect(find.byType(JourneyAvatar), findsNothing);
  });

  // RA-BE-176 (D124): the history keeps no guest's or member's name; the
  // server reads it now from the guest or member, «محذوف» once gone.
  test('a guest is named from the server, not from the snapshot', () {
    final live = ContributionHistoryEvent.fromJson({
      ..._json(
        'g1',
        at: '2026-08-02T10:00:00.000Z',
        section: 'GUESTS',
        entityType: 'GUEST',
        snapshot: const {'side': 'GROOM'},
      ),
      'subjectName': 'سالم',
    });
    expect(activityLine(live, self: false), 'أضاف الضيف سالم');
    // NEW-994: in the bride's plan a woman added a woman guest; it read
    // «نورة أضاف الضيف أسماء».
    expect(
      activityLine(live, self: false, feminine: true, brideGuests: true),
      'أضافت الضيفة سالم',
    );
    final gone = ContributionHistoryEvent.fromJson({
      ..._json(
        'g2',
        at: '2026-08-02T10:00:00.000Z',
        section: 'GUESTS',
        entityType: 'GUEST',
        snapshot: const {'side': 'GROOM'},
      ),
      'subjectName': 'محذوف',
    });
    expect(activityLine(gone, self: true), 'أضفت الضيف محذوف');
  });

  // RA-MO-272 (batch 8): a right taken away read as a bare «أنت سجّلت».
  test('a right taken away says which, not «سجّلت»', () {
    final revoked = _event(
      'r1',
      section: 'MONEY',
      entityType: 'SECTION',
      action: 'SECTION_REVOKED',
      snapshot: {'status': 'REVOKED'},
    );
    expect(activityLine(revoked, self: true), 'بلا صلاحية المال من الآن');
    expect(activityLine(revoked, self: false), 'بلا صلاحية المال من الآن');
  });

  test('merged lists hold back rows older than a list still paging', () async {
    final api = _PagingApi();
    final provider = ContributionHistoryProvider(api);
    addTearDown(provider.dispose);

    await provider.load(
      'plan-1',
      actors: const [
        ContributionActor(userId: 'a', name: 'صالح'),
        ContributionActor(userId: 'b', name: 'الوالد'),
      ],
    );
    // «a» has an older page; «b»'s old row waits for it.
    expect(provider.activities.map((row) => row.event.id), ['a1']);
    expect(provider.hasMore, isTrue);

    await provider.loadMore();
    expect(provider.activities.map((row) => row.event.id), ['a1', 'a2', 'b1']);
    expect(provider.activities.map((row) => row.actor?.name), [
      'صالح',
      'صالح',
      'الوالد',
    ]);
    expect(provider.hasMore, isFalse);
  });
}

Future<void> _pump(WidgetTester tester, _Api api) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 1400);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SharingProvider>.value(
          value: SharingProvider(api),
        ),
        ChangeNotifierProvider<ContributionHistoryProvider>.value(
          value: ContributionHistoryProvider(api),
        ),
      ],
      child: const MaterialApp(
        home: ContributionHistoryScreen(weddingPlanId: 'plan-1'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

typedef _Request = ({String? section, String? contributorUserId, int offset});

class _Api extends SharingApi {
  _Api({
    required this.owner,
    this.partnerBride = false,
    this.salehGender,
    this.syncedLate = false,
  }) : super(ApiClient(tokenProvider: () async => null));

  final bool owner;
  final bool syncedLate;
  final bool partnerBride;
  final ParticipantGender? salehGender;
  final List<_Request> requests = [];
  int membersCalls = 0;

  @override
  Future<PlanAccessPermissions> getMyPlanPermissions(
    String weddingPlanId,
  ) async => owner
      ? PlanAccessPermissions.owner(weddingPlanId: weddingPlanId)
      : PlanAccessPermissions(
          weddingPlanId: weddingPlanId,
          isOwner: false,
          canViewMoney: false,
          canManageMoney: false,
        );

  @override
  Future<List<SharedMember>> getSharedMembers(String weddingPlanId) async {
    membersCalls += 1;
    return [
      _member(
        'saleh',
        'صالح',
        role: partnerBride ? 'BRIDE' : 'HELPER',
        gender: salehGender,
      ),
      _member('father', 'الوالد'),
    ];
  }

  @override
  Future<List<PlanInvite>> getPlanInvites(String weddingPlanId) async =>
      const [];

  @override
  Future<ContributionHistoryResponse> getContributionHistory(
    String weddingPlanId, {
    int limit = 100,
    int offset = 0,
    String? section,
    String? contributorUserId,
  }) async {
    requests.add((
      section: section,
      contributorUserId: contributorUserId,
      offset: offset,
    ));
    final events = switch (contributorUserId) {
      // The server's order: the row recorded last comes first.
      'user-saleh' when syncedLate => [
        _json(
          'e-synced',
          at: '2026-09-20T09:00:00.000Z',
          captured: '2026-11-20T09:00:00.000Z',
          snapshot: {'title': 'حدد موعد العرس'},
        ),
        _json(
          'e-november',
          at: '2026-11-19T09:00:00.000Z',
          snapshot: {'title': 'اطبع الكروت'},
        ),
      ],
      'user-father' when syncedLate => <Map<String, dynamic>>[],
      'user-saleh' => [
        _json(
          'e-saleh',
          at: '2026-08-02T16:45:00.000Z',
          entityType: 'TASK',
          action: 'COMPLETED',
          snapshot: {'title': 'استلم البدلة'},
        ),
      ],
      'user-father' => [
        _json(
          'e-father',
          at: '2026-08-02T05:05:00.000Z',
          section: 'GUESTS',
          entityType: 'GUEST',
          action: 'CREATED',
          snapshot: {'displayName': 'آل السقاف'},
        ),
      ],
      _ => [
        _json(
          'e-self',
          at: '2026-08-02T08:00:00.000Z',
          entityType: 'TASK',
          action: 'COMPLETED',
          snapshot: {'title': 'اطبع الكروت'},
        ),
      ],
    };
    return ContributionHistoryResponse.fromJson({
      'historyCoverageStartsAt': '2026-08-01T00:00:00.000Z',
      'total': events.length,
      'events': events,
    });
  }
}

class _PagingApi extends SharingApi {
  _PagingApi() : super(ApiClient(tokenProvider: () async => null));

  @override
  Future<ContributionHistoryResponse> getContributionHistory(
    String weddingPlanId, {
    int limit = 100,
    int offset = 0,
    String? section,
    String? contributorUserId,
  }) async {
    final events = switch ((contributorUserId, offset)) {
      ('a', 0) => [_json('a1', at: '2026-08-05T10:00:00.000Z')],
      ('a', _) => [_json('a2', at: '2026-08-03T10:00:00.000Z')],
      _ => [_json('b1', at: '2026-08-02T10:00:00.000Z')],
    };
    return ContributionHistoryResponse.fromJson({
      'historyCoverageStartsAt': '2026-08-01T00:00:00.000Z',
      'total': contributorUserId == 'a' ? 2 : 1,
      'events': events,
    });
  }
}

SharedMember _member(
  String id,
  String name, {
  String role = 'HELPER',
  ParticipantGender? gender,
}) => SharedMember(
  gender: gender,
  id: 'member-$id',
  weddingPlanId: 'plan-1',
  userId: 'user-$id',
  user: SharedMemberUser(id: 'user-$id', name: name, phone: '+967771554220'),
  role: role,
  canViewMoney: false,
  canManageTasks: true,
  canManageMoney: false,
  createdAt: DateTime(2026, 7, 16),
  updatedAt: DateTime(2026, 7, 16),
);

Map<String, dynamic> _json(
  String id, {
  required String at,
  String? captured,
  String section = 'TASKS',
  String entityType = 'TASK',
  String action = 'CREATED',
  Map<String, dynamic> snapshot = const {'title': 'مهمة'},
}) => {
  'id': id,
  'section': section,
  'entityType': entityType,
  'action': action,
  'occurredAt': at,
  'capturedAt': captured ?? at,
  'snapshot': snapshot,
};

ContributionHistoryEvent _event(
  String id, {
  required String section,
  required String entityType,
  required String action,
  required Map<String, dynamic> snapshot,
}) => ContributionHistoryEvent.fromJson(
  _json(
    id,
    at: '2026-08-02T10:00:00.000Z',
    section: section,
    entityType: entityType,
    action: action,
    snapshot: snapshot,
  ),
);
