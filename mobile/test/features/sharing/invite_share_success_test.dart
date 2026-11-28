import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/core/session/safe_user.dart';
import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/utils/app_clock.dart';
import 'package:aarast_mobile/features/sharing/data/sharing_api.dart';
import 'package:aarast_mobile/features/sharing/models/plan_access_permissions.dart';
import 'package:aarast_mobile/features/sharing/models/shared_member.dart';
import 'package:aarast_mobile/features/sharing/providers/sharing_provider.dart';
import 'package:aarast_mobile/features/sharing/screens/sharing_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// g06 «أضف مشارك», opened by the add route over the participants list.

void main() {
  testWidgets(
    'the helper preset sends HELPER with its flags for 7 days, once',
    (tester) async {
      final api = _FakeSharingApi(createDeliveryStatus: 'DELIVERED');
      final provider = SharingProvider(api);
      await _pumpScreen(tester, provider: provider);

      expect(find.text('أضف مشاركًا'), findsWidgets);
      await _fill(tester, name: 'صالح', phone: '771554220');
      await tester.tap(find.byKey(const ValueKey('participant-send')));
      await tester.tap(
        find.byKey(const ValueKey('participant-send')),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();

      expect(api.createCalls, 1);
      final sent = api.lastCreate!;
      expect(sent['role'], 'HELPER');
      expect(sent['name'], 'صالح');
      expect(sent['phone'], '771554220');
      expect(sent['canManageTasks'], isTrue);
      expect(sent['canManageGuests'], isTrue);
      expect(sent['canManageProviders'], isTrue);
      expect(sent['canViewMoney'], isFalse);
      expect(sent['canManageMoney'], isFalse);
      expect(sent['canEditPlan'], isFalse);
      expect(sent['canInviteMembers'], isFalse);
      expect(sent['expiresInDays'], 7);
      // Delivered: the sheet closes and says so.
      expect(find.byKey(const ValueKey('participant-send')), findsNothing);
      expect(find.textContaining('وصلته الدعوة على واتساب'), findsOneWidget);
      expect(provider.invites.single.token, provider.invites.single.id);
      await _settleToast(tester);
    },
  );

  testWidgets('each ready role maps to today\'s role and flags (C63)', (
    tester,
  ) async {
    final api = _FakeSharingApi(createDeliveryStatus: 'DELIVERED');
    await _pumpScreen(tester, provider: SharingProvider(api));

    // Only the three roles of today; no bride and no rafd writer.
    expect(find.text('العروسة'), findsNothing);
    expect(find.text('كاتب الرفد'), findsNothing);
    expect(find.text('الرفد'), findsNothing);
    expect(find.textContaining('أقساط'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('participant-preset-FAMILY')));
    await tester.pump();
    await _fill(tester, name: 'الوالد', phone: '777123456');
    await tester.tap(find.byKey(const ValueKey('participant-send')));
    await tester.pumpAndSettle();
    expect(api.lastCreate!['role'], 'FAMILY');
    expect(api.lastCreate!['canManageTasks'], isTrue);
    expect(api.lastCreate!['canManageGuests'], isTrue);
    expect(api.lastCreate!['canManageProviders'], isFalse);
    expect(api.lastCreate!['canViewMoney'], isFalse);
    await _settleToast(tester);
  });

  testWidgets('«يشوف بس» sends VIEWER with no section rights', (tester) async {
    final api = _FakeSharingApi(createDeliveryStatus: 'DELIVERED');
    await _pumpScreen(tester, provider: SharingProvider(api));

    await tester.tap(find.byKey(const ValueKey('participant-preset-VIEWER')));
    await tester.pump();
    await _fill(tester, name: 'عادل', phone: '777123456');
    await tester.tap(find.byKey(const ValueKey('participant-send')));
    await tester.pumpAndSettle();
    final sent = api.lastCreate!;
    expect(sent['role'], 'VIEWER');
    for (final flag in [
      'canManageTasks',
      'canManageGuests',
      'canManageProviders',
      'canViewMoney',
      'canManageMoney',
    ]) {
      expect(sent[flag], isFalse, reason: flag);
    }
    await _settleToast(tester);
  });

  testWidgets('money has three levels; the other sections have two', (
    tester,
  ) async {
    final api = _FakeSharingApi(createDeliveryStatus: 'DELIVERED');
    await _pumpScreen(tester, provider: SharingProvider(api));

    Finder level(String section, String word) => find.descendant(
      of: find.byKey(ValueKey('participant-level-$section')),
      matching: find.text(word),
    );
    // D80: every participant reads tasks, guests and providers; only the
    // money can be closed.
    for (final section in ['المهام', 'الضيوف', 'المزوّدون']) {
      expect(level(section, 'يرى'), findsOneWidget, reason: section);
      expect(level(section, 'يعدّل'), findsOneWidget, reason: section);
      expect(level(section, 'لا'), findsNothing, reason: section);
    }
    expect(level('المال', 'لا'), findsOneWidget);
    expect(level('المال', 'يرى'), findsOneWidget);
    expect(level('المال', 'يعدّل'), findsOneWidget);

    // «يشوف» shows money without changing it; tasks off.
    await tester.tap(level('المال', 'يرى'));
    await tester.pump();
    await tester.tap(level('المهام', 'يرى'));
    await tester.pump();
    await _fill(tester, name: 'صالح', phone: '777123456');
    await tester.tap(find.byKey(const ValueKey('participant-send')));
    await tester.pumpAndSettle();
    expect(api.lastCreate!['role'], 'HELPER');
    expect(api.lastCreate!['canViewMoney'], isTrue);
    expect(api.lastCreate!['canManageMoney'], isFalse);
    expect(api.lastCreate!['canManageTasks'], isFalse);
    await _settleToast(tester);
  });

  testWidgets('«المال: يعدّل» sends both money flags', (tester) async {
    final api = _FakeSharingApi(createDeliveryStatus: 'DELIVERED');
    await _pumpScreen(tester, provider: SharingProvider(api));

    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('participant-level-المال')),
        matching: find.text('يعدّل'),
      ),
    );
    await tester.pump();
    await _fill(tester, name: 'صالح', phone: '777123456');
    await tester.tap(find.byKey(const ValueKey('participant-send')));
    await tester.pumpAndSettle();
    expect(api.lastCreate!['canViewMoney'], isTrue);
    expect(api.lastCreate!['canManageMoney'], isTrue);
    await _settleToast(tester);
  });

  testWidgets('a wrong number is caught before anything is sent', (
    tester,
  ) async {
    final api = _FakeSharingApi(createDeliveryStatus: 'DELIVERED');
    await _pumpScreen(tester, provider: SharingProvider(api));

    await _fill(tester, name: 'صالح', phone: '12');
    await tester.tap(find.byKey(const ValueKey('participant-send')));
    await tester.pumpAndSettle();
    expect(api.createCalls, 0);
    expect(find.text('اكتب رقم جوال يمني صحيح'), findsOneWidget);
  });

  testWidgets('J2-12: the signed-in number is caught before anything is sent', (
    tester,
  ) async {
    final api = _FakeSharingApi(createDeliveryStatus: 'DELIVERED');
    await _pumpScreen(
      tester,
      provider: SharingProvider(api),
      selfPhone: '+967777123456',
    );

    // The same number however it is typed.
    await _fill(tester, name: 'أنا', phone: '777 123 456');
    await tester.tap(find.byKey(const ValueKey('participant-send')));
    await tester.pumpAndSettle();
    expect(api.createCalls, 0);
    expect(find.text('هذا رقمك أنت، الدعوة لغيرك'), findsOneWidget);
  });

  testWidgets('D80: the sheet says what every participant reads', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      provider: SharingProvider(
        _FakeSharingApi(createDeliveryStatus: 'DELIVERED'),
      ),
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('participant-access-note')),
        matching: find.text(
          'كل مشارك يرى أسماء الضيوف والمهام والحجوزات، ويعدّل فقط في '
          'القسم الذي تفتحه له. أرقام جوالات الضيوف لك ولمن أضافهم، '
          'ومصادر مالك وسُلفك تبقى لك.',
        ),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('اللي أضافه هو أو اللي عليه'), findsNothing);
  });

  testWidgets('failed delivery keeps the sheet open with the link to copy', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final api = _FakeSharingApi(createDeliveryStatus: 'UNAVAILABLE');
    await _pumpScreen(tester, provider: SharingProvider(api));

    await _fill(tester, name: 'أمينة', phone: '777123456');
    await tester.tap(find.byKey(const ValueKey('participant-send')));
    await tester.pumpAndSettle();

    expect(api.createCalls, 1);
    expect(find.byKey(const ValueKey('invite-created-view')), findsOneWidget);
    expect(find.text('الدعوة جاهزة'), findsOneWidget);
    expect(
      find.textContaining('لم نتمكن من إرسالها على واتساب'),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('invite-created-view')),
        matching: find.textContaining('الرابط يعمل 7 أيام'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('invite-copy-link')));
    await tester.pumpAndSettle();
    expect(find.textContaining('نسخنا الرابط'), findsOneWidget);
    // The first link is copied as it is; no new link was minted.
    expect(copied, endsWith('abcdefghijklmnopqrstuvwxyzABCDEFGH123456789'));
    await _settleToast(tester);
    await tester.tap(find.byKey(const ValueKey('invite-done')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('invite-created-view')), findsNothing);
  });

  testWidgets('uncertain delivery never claims WhatsApp delivered it', (
    tester,
  ) async {
    final api = _FakeSharingApi(createDeliveryStatus: 'UNCERTAIN');
    await _pumpScreen(tester, provider: SharingProvider(api));

    await _fill(tester, name: 'أمينة', phone: '777123456');
    await tester.tap(find.byKey(const ValueKey('participant-send')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('invite-created-view')), findsOneWidget);
    // Named, not «وصلته», which made «أمينة» a man.
    expect(find.textContaining('لم نتأكد من وصولها لـأمينة'), findsOneWidget);
    expect(find.textContaining('وصلته الدعوة'), findsNothing);
    expect(find.byKey(const ValueKey('invite-copy-link')), findsOneWidget);
  });

  testWidgets(
    'a number already waiting gets a new link with the chosen levels',
    (tester) async {
      final api = _FakeSharingApi(
        createDeliveryStatus: 'DELIVERED',
        existingInvites: [
          _invite(
            weddingPlanId: 'plan-1',
            role: 'VIEWER',
            deliveryStatus: 'UNAVAILABLE',
          ),
        ],
      );
      await _pumpScreen(tester, provider: SharingProvider(api));

      await tester.tap(find.byKey(const ValueKey('participant-preset-FAMILY')));
      await tester.pump();
      await _fill(tester, name: 'أمينة', phone: '777123456');
      await tester.tap(find.byKey(const ValueKey('participant-send')));
      await tester.pumpAndSettle();

      expect(api.createCalls, 0);
      expect(api.reissueCalls, 1);
      expect(api.lastReissueRole, 'FAMILY');
      expect(api.lastReissueCanManageTasks, isTrue);
      expect(find.textContaining('والقديم لم يعد يعمل'), findsOneWidget);
      await _settleToast(tester);
    },
  );

  testWidgets('a number already waiting honors its persisted cooldown', (
    tester,
  ) async {
    final api = _FakeSharingApi(
      createDeliveryStatus: 'DELIVERED',
      existingInvites: [
        _invite(
          weddingPlanId: 'plan-1',
          role: 'VIEWER',
          deliveryStatus: 'UNCERTAIN',
          deliveryRetryAvailableAt: appNow().add(const Duration(seconds: 60)),
        ),
      ],
    );
    await _pumpScreen(tester, provider: SharingProvider(api));

    await _fill(tester, name: 'أمينة', phone: '777123456');
    await tester.tap(find.byKey(const ValueKey('participant-send')));
    await tester.pump();

    expect(api.createCalls, 0);
    expect(api.reissueCalls, 0);
    expect(
      find.textContaining('يمكنك أن ترسل له رابطًا جديدًا بعد'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 61));
  });

  testWidgets('only the current plan\'s waiting invite is reissued', (
    tester,
  ) async {
    final api = _FakeSharingApi(
      createDeliveryStatus: 'DELIVERED',
      invitesByPlan: {
        'plan-old': [
          _invite(
            id: 'invite-old',
            weddingPlanId: 'plan-old',
            role: 'VIEWER',
            deliveryStatus: 'UNAVAILABLE',
          ),
        ],
        'plan-new': [
          _invite(
            id: 'invite-new',
            weddingPlanId: 'plan-new',
            role: 'VIEWER',
            deliveryStatus: 'UNAVAILABLE',
          ),
        ],
      },
    );
    final provider = SharingProvider(api);
    await provider.loadMembers('plan-old');

    await _pumpScreen(tester, provider: provider, weddingPlanId: 'plan-new');
    await _fill(tester, name: 'أمينة', phone: '777123456');
    await tester.tap(find.byKey(const ValueKey('participant-send')));
    await tester.pumpAndSettle();

    expect(api.createCalls, 0);
    expect(api.reissueCalls, 1);
    expect(api.lastReissueInviteId, 'invite-new');
    // Q-67: the new link carries what the owner just said of them.
    expect(api.lastReissueGender, ParticipantGender.male);
    await _settleToast(tester);
  });

  // Q-67 (أ, D127): the history spoke of a mother or a sister as «سجّل»,
  // because only the partner role told a participant's gender. The sheet
  // asks it, and the invite carries it to the server.
  testWidgets('Q-67: the sheet asks «ذكر أم أنثى؟» and sends the answer', (
    tester,
  ) async {
    final api = _FakeSharingApi(createDeliveryStatus: 'DELIVERED');
    await _pumpScreen(tester, provider: SharingProvider(api));

    expect(find.text('ذكر أم أنثى؟'), findsOneWidget);
    await _fill(tester, name: 'أم سلمى', phone: '777123456', gender: 'FEMALE');
    await tester.tap(find.byKey(const ValueKey('participant-send')));
    await tester.pumpAndSettle();

    expect(api.createCalls, 1);
    expect(api.lastCreate!['gender'], 'FEMALE');
    // The note after it is sent speaks of her.
    expect(find.textContaining('وصلتها الدعوة على واتساب'), findsOneWidget);
    await _settleToast(tester);
  });

  testWidgets('Q-67: nothing is sent before «ذكر» or «أنثى» is chosen', (
    tester,
  ) async {
    final api = _FakeSharingApi(createDeliveryStatus: 'DELIVERED');
    await _pumpScreen(tester, provider: SharingProvider(api));

    await _fill(tester, name: 'صالح', phone: '777123456', gender: null);
    await tester.tap(find.byKey(const ValueKey('participant-send')));
    await tester.pumpAndSettle();

    expect(api.createCalls, 0);
    expect(find.text('اختر ذكرًا أو أنثى'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('participant-gender-MALE')));
    await tester.pump();
    expect(find.text('اختر ذكرًا أو أنثى'), findsNothing);
    await tester.ensureVisible(find.byKey(const ValueKey('participant-send')));
    await tester.tap(find.byKey(const ValueKey('participant-send')));
    await tester.pumpAndSettle();
    expect(api.lastCreate!['gender'], 'MALE');
    await _settleToast(tester);
  });

  testWidgets('clipboard failure shows the one-time link to copy by hand', (
    tester,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          throw PlatformException(code: 'clipboard_unavailable');
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await _pumpScreen(
      tester,
      provider: SharingProvider(
        _FakeSharingApi(createDeliveryStatus: 'UNAVAILABLE'),
      ),
    );
    await _fill(tester, name: 'أمينة', phone: '777123456');
    await tester.tap(find.byKey(const ValueKey('participant-send')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('invite-copy-link')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('invite-link-manual-copy-fallback')),
      findsOneWidget,
    );
    expect(
      find.textContaining('abcdefghijklmnopqrstuvwxyzABCDEFGH123456789'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}

Future<void> _fill(
  WidgetTester tester, {
  required String name,
  required String phone,
  // Q-67: the sheet asks «ذكر أم أنثى؟» before it sends.
  String? gender = 'MALE',
}) async {
  if (gender != null) {
    final chip = find.byKey(ValueKey('participant-gender-$gender'));
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pump();
  }
  await tester.enterText(
    find.descendant(
      of: find.byKey(const ValueKey('participant-name')),
      matching: find.byType(TextField),
    ),
    name,
  );
  await tester.enterText(
    find.descendant(
      of: find.byKey(const ValueKey('participant-phone-field')),
      matching: find.byType(TextField),
    ),
    phone,
  );
  await tester.pump();
  await tester.ensureVisible(find.byKey(const ValueKey('participant-send')));
  await tester.pumpAndSettle();
}

Future<void> _settleToast(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 6));
  await tester.pumpAndSettle();
}

Future<void> _pumpScreen(
  WidgetTester tester, {
  required SharingProvider provider,
  String weddingPlanId = 'plan-1',
  String? selfPhone,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(420, 1600);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final authStorage = AuthStorage(preferences);
  await authStorage.saveSession(
    accessToken: 'invite-share-test-token',
    user: SafeUser(
      id: 'user-1',
      name: 'رشاد',
      phone: selfPhone,
      role: 'USER',
      status: 'ACTIVE',
    ),
  );

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AuthStorage>.value(value: authStorage),
        ChangeNotifierProvider<SharingProvider>.value(value: provider),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: SharingScreen(weddingPlanId: weddingPlanId, startAdding: true),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byType(JourneyLevelSwitch), findsNWidgets(4));
}

class _FakeSharingApi extends SharingApi {
  _FakeSharingApi({
    required this.createDeliveryStatus,
    this.existingInvites = const [],
    this.invitesByPlan = const {},
  }) : super(ApiClient(tokenProvider: () async => null));

  final String createDeliveryStatus;
  final List<PlanInvite> existingInvites;
  final Map<String, List<PlanInvite>> invitesByPlan;
  int createCalls = 0;
  int reissueCalls = 0;
  Map<String, Object?>? lastCreate;
  String? lastReissueInviteId;
  String? lastReissueRole;
  bool? lastReissueCanManageTasks;
  ParticipantGender? lastReissueGender;

  @override
  Future<List<SharedMember>> getSharedMembers(String weddingPlanId) async {
    return const [];
  }

  @override
  Future<List<PlanInvite>> getPlanInvites(String weddingPlanId) async {
    return [
      ...invitesByPlan[weddingPlanId] ?? existingInvites,
      ..._created.where((invite) => invite.weddingPlanId == weddingPlanId),
    ];
  }

  @override
  Future<PlanAccessPermissions> getMyPlanPermissions(
    String weddingPlanId,
  ) async {
    return PlanAccessPermissions.owner(weddingPlanId: weddingPlanId);
  }

  @override
  Future<PlanInvite> createPlanInvite({
    required String weddingPlanId,
    required String phone,
    String? name,
    required String role,
    required bool canViewMoney,
    required bool canEditPlan,
    required bool canManageTasks,
    required bool canManageGuests,
    required bool canManageProviders,
    required bool canInviteMembers,
    required bool canManageMoney,
    required bool receiveNotifications,
    ParticipantGender? gender,
    int expiresInDays = 7,
  }) async {
    createCalls += 1;
    lastCreate = {
      'phone': phone,
      'name': name,
      'gender': gender?.wire,
      'role': role,
      'canViewMoney': canViewMoney || canManageMoney,
      'canEditPlan': canEditPlan,
      'canManageTasks': canManageTasks,
      'canManageGuests': canManageGuests,
      'canManageProviders': canManageProviders,
      'canInviteMembers': canInviteMembers,
      'canManageMoney': canManageMoney,
      'expiresInDays': expiresInDays,
    };
    final created = _invite(
      weddingPlanId: weddingPlanId,
      role: role,
      deliveryStatus: createDeliveryStatus,
      canManageTasks: canManageTasks,
      gender: gender,
    );
    // The list is read again once the sheet closes (RA-MO-270), and a
    // server lists the invite it has just made: without its raw link,
    // which it keeps only as a hash.
    _created.add(created.withIdentityToken());
    return created;
  }

  final List<PlanInvite> _created = [];

  @override
  Future<PlanInvite> reissuePlanInvite({
    required String weddingPlanId,
    required String inviteId,
    String? role,
    bool? canViewMoney,
    bool? canEditPlan,
    bool? canManageTasks,
    bool? canManageGuests,
    bool? canManageProviders,
    bool? canInviteMembers,
    bool? canManageMoney,
    bool? receiveNotifications,
    ParticipantGender? gender,
  }) async {
    reissueCalls += 1;
    lastReissueInviteId = inviteId;
    lastReissueRole = role;
    lastReissueCanManageTasks = canManageTasks;
    lastReissueGender = gender;
    return _invite(
      id: inviteId,
      weddingPlanId: weddingPlanId,
      role: role ?? 'VIEWER',
      deliveryStatus: 'DELIVERED',
      canManageTasks: canManageTasks ?? false,
      gender: gender,
    );
  }
}

PlanInvite _invite({
  String id = 'invite-1',
  required String weddingPlanId,
  required String role,
  required String deliveryStatus,
  bool canManageTasks = false,
  DateTime? deliveryRetryAvailableAt,
  ParticipantGender? gender,
}) {
  return PlanInvite(
    gender: gender,
    id: id,
    weddingPlanId: weddingPlanId,
    token: 'abcdefghijklmnopqrstuvwxyzABCDEFGH123456789',
    role: role,
    status: 'PENDING',
    expiresAt: DateTime(2026, 8),
    canViewMoney: false,
    canEditPlan: false,
    canManageTasks: canManageTasks,
    canManageGuests: false,
    canManageProviders: false,
    canInviteMembers: false,
    canManageMoney: false,
    deliveryStatus: deliveryStatus,
    deliveryRetryAvailableAt: deliveryRetryAvailableAt,
    phone: '+967777123456',
    name: 'أمينة',
    inviterName: 'رشاد',
    weddingPlanTitle: 'عرس رشاد وسارة',
  );
}
