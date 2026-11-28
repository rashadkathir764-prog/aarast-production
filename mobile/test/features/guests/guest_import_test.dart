import 'package:aarast_mobile/core/contacts/contact_picker_service.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/features/guests/data/guests_api.dart';
import 'package:aarast_mobile/features/guests/models/guest.dart';
import 'package:aarast_mobile/features/guests/models/guest_import.dart';
import 'package:aarast_mobile/features/guests/providers/guests_provider.dart';
import 'package:aarast_mobile/features/guests/screens/guest_import_screen.dart';
import 'package:aarast_mobile/shared/models/contact_phone_draft.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../support/app_route_table.dart';

// e03 from the contacts and w28 a pasted list: many guests in one go,
// whoever the plan already has marked and never added twice.

Guest _guest(String id, String name, {String? phone}) {
  final now = DateTime.utc(2026, 10, 15);
  return Guest(
    id: id,
    weddingPlanId: 'plan-1',
    name: name,
    phone: phone,
    side: 'OTHER',
    status: 'INVITED',
    seatsCount: 1,
    createdAt: now,
    updatedAt: now,
  );
}

class _Api extends GuestsApi {
  _Api(this.guests, {this.groups = const []})
    : super(ApiClient(tokenProvider: () async => null));

  final List<Guest> guests;
  final List<GuestGroup> groups;
  final sent = <({String name, String? phone})>[];
  String? sentGroupId;
  Set<String> refuseNames = const {};

  /// Guests made so far, so each has its own id across the parts sent.
  int made = 0;

  /// How many parts the list went in.
  int calls = 0;

  @override
  Future<List<Guest>> getGuests(String weddingPlanId) async => guests;

  @override
  Future<List<GuestGroup>> getGroups(String weddingPlanId) async => groups;

  @override
  Future<GuestSummary> getSummary({
    required String weddingPlanId,
    List<Guest>? localGuests,
    List<GuestGroup>? localGroups,
  }) async =>
      GuestSummary.fromGuests(weddingPlanId: weddingPlanId, guests: guests);

  @override
  Future<
    ({
      List<Guest> created,
      List<({String name, String? phone})> refused,
      String? reason,
    })
  >
  createGuestsBulk({
    required String weddingPlanId,
    required List<({String name, String? phone})> people,
    String? groupId,
  }) async {
    calls += 1;
    sent.addAll(people);
    sentGroupId = groupId;
    // RA-MO-34: the server refuses the people named in [refuseNames].
    final added = [
      for (final person in people)
        if (!refuseNames.contains(person.name)) person,
    ];
    return (
      created: [
        for (var i = 0; i < added.length; i++)
          _guest('new-${made++}', added[i].name, phone: added[i].phone),
      ],
      refused: [
        for (final person in people)
          if (refuseNames.contains(person.name)) person,
      ],
      reason: refuseNames.isEmpty ? null : 'هذا الضيف مضاف مسبقًا',
    );
  }
}

Future<_Api> _pump(
  WidgetTester tester, {
  required GuestImportSource source,
  List<Guest> guests = const [],
  List<GuestGroup> groups = const [],
  List<ContactPhoneDraft> contacts = const [],
  Set<String> refuseNames = const {},
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 1400);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'aarast_access_token': 'token'});
  final storage = AuthStorage(await SharedPreferences.getInstance());
  final api = _Api(guests, groups: groups)..refuseNames = refuseNames;
  final provider = GuestsProvider(api);
  await provider.loadGuests('plan-1');
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AuthStorage>.value(value: storage),
        ChangeNotifierProvider<GuestsProvider>.value(value: provider),
      ],
      child: MaterialApp.router(
        builder: (context, child) =>
            Directionality(textDirection: TextDirection.rtl, child: child!),
        routerConfig: GoRouter(
          initialLocation: '/import',
          routes: [
            GoRoute(
              path: '/import',
              builder: (context, state) => GuestImportScreen(
                weddingPlanId: 'plan-1',
                source: source,
                loadContacts: () async => contacts,
                // D112 (Q-10): the person said yes to the app's page.
                confirmAccess: (_) async => true,
              ),
            ),
            GoRoute(
              path: appRoute('/wedding-plans/:id/guests'),
              builder: (context, state) => const Text('قائمة الضيوف'),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

final _add = find.byKey(const ValueKey('import-add'));

Future<void> _tapAdd(WidgetTester tester) async {
  await tester.ensureVisible(_add);
  await tester.tap(_add);
  await tester.pumpAndSettle();
}

void main() {
  group('reading a pasted list', () {
    test('takes the name and an optional number in any place', () {
      final people = parseGuestLines(
        'عبدالله الحمدي 771 234 567\n'
        '\n'
        'يحيى السنيدار\n'
        '٧٧٣٤٥٦٧٨٩ - أحمد ناجي\n'
        '   \n'
        '777123456',
      );
      expect(people, [
        (name: 'عبدالله الحمدي', phone: '771234567'),
        (name: 'يحيى السنيدار', phone: null),
        (name: 'أحمد ناجي', phone: '773456789'),
      ]);
    });

    // RA-MO-223: a long list said nothing until all of it was sent, and
    // leaving midway left no result; it goes in parts, each counted and
    // put on the list as it lands.
    test('a long list goes in parts, counted as it lands', () async {
      final api = _Api(const []);
      final provider = GuestsProvider(api);
      await provider.loadGuests('plan-1');
      final seen = <int>[];
      provider.addListener(() {
        final progress = provider.importProgress;
        if (progress != null && !seen.contains(progress.done)) {
          seen.add(progress.done);
        }
      });

      final added = await provider.addGuests(
        weddingPlanId: 'plan-1',
        people: [for (var i = 0; i < 25; i++) (name: 'ضيف $i', phone: null)],
      );

      expect(added, 25);
      expect(api.calls, 3);
      expect(seen, [0, 10, 20, 25]);
      expect(provider.guests, hasLength(25));
      expect(provider.importProgress, isNull);
    });

    // RA-MO-231: a second number stayed in the name, and a line of a number
    // alone fell away with no word.
    test('a second number leaves the name, a number alone is counted', () {
      const text = 'صالح علي 771234567 / 733456789\n777123456\nعلي';
      expect(parseGuestLines(text), [
        (name: 'صالح علي', phone: '771234567'),
        (name: 'علي', phone: null),
      ]);
      expect(unnamedGuestLines(text), 1);
    });

    // RA-BE-15/16: a name the server would refuse held the queued import as
    // «السيرفر رفضه»; it stops at the server's 120, counted as the phone and
    // the server both count (a letter with its marks is one).
    test(
      'a name longer than the server takes is cut, counted by character',
      () {
        final long = 'مُحَمَّد ' * 30; // 30 names of 4 characters and a space.
        final [candidate] = markGuestCandidates([
          (name: long, phone: null),
        ], []);
        expect(candidate.name.characters.length, lessThanOrEqualTo(120));
        expect(candidate.name.characters.length, greaterThan(110));
        expect(candidate.name, startsWith('مُحَمَّد'));
        // A name inside the limit is kept whole.
        final [short] = markGuestCandidates([
          (name: 'مُحَمَّد علي', phone: null),
        ], []);
        expect(short.name, 'مُحَمَّد علي');
      },
    );

    test('marks who the plan has and who repeats in the list', () {
      final candidates = markGuestCandidates(
        [
          (name: 'أحمد', phone: '777123456'),
          (name: 'سالم', phone: null),
          (name: 'سالم', phone: null),
          (name: 'علي', phone: '771000000'),
          (name: 'علي ثاني', phone: '+967 771000000'),
          (name: 'خالد', phone: '123'),
        ],
        [_guest('g1', 'أحمد ناجي', phone: '+967777123456')],
      );
      expect(candidates[0].existing?.id, 'g1');
      expect(candidates[1].isDuplicate, isFalse);
      expect(candidates[1].sameName, isNull);
      expect(candidates[2].repeated, isTrue);
      expect(candidates[3].isDuplicate, isFalse);
      expect(candidates[3].phone, '+967771000000');
      expect(candidates[4].repeated, isTrue);
      // A wrong number does not fail the list: the guest goes in without it.
      expect(candidates[5].phone, isNull);
      expect(candidates[5].badPhone, '123');
      expect(candidates[5].isDuplicate, isFalse);
    });

    test('groups contacts by family when two or more share it', () {
      final sections = groupByFamily([
        'عبدالله الحمدي',
        'صالح الحمدي',
        'محمد',
        'يحيى السنيدار',
      ]);
      expect(sections.first.family, 'آل الحمدي');
      expect(sections.first.members, [0, 1]);
      expect(sections.last.family, isNull);
      expect(sections.last.members, [2, 3]);
    });
  });

  testWidgets('w28 adds the new lines and skips who is already there', (
    tester,
  ) async {
    const group = GuestGroup(
      id: 'g-hara',
      weddingPlanId: 'plan-1',
      name: 'الحارة',
    );
    final api = await _pump(
      tester,
      source: GuestImportSource.paste,
      guests: [_guest('g1', 'أحمد ناجي', phone: '+967777123456')],
      groups: const [group],
    );
    expect(find.text('أضف قائمة ضيوف'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('import-paste')).hitTestable().first,
      'عبدالله الحمدي 771234567\nيحيى السنيدار\nأحمد ناجي 777123456',
    );
    await tester.pumpAndSettle();

    expect(find.text('فهمناها هكذا'), findsOneWidget);
    expect(find.text('بدون رقم'), findsOneWidget);
    expect(find.text('موجود من قبل · لا نضيفه مرتين'), findsOneWidget);
    expect(find.text('أضف ضيفين'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('import-group-g-hara')));
    await tester.pumpAndSettle();
    await _tapAdd(tester);

    expect(api.sent, [
      (name: 'عبدالله الحمدي', phone: '+967771234567'),
      (name: 'يحيى السنيدار', phone: null),
    ]);
    expect(api.sentGroupId, 'g-hara');
    expect(find.text('قائمة الضيوف'), findsOneWidget);
  });

  // RA-MO-61: a name already on the list without a number may be another
  // person; it was refused as «موجود من قبل» with no way to add it.
  testWidgets('a same name without a number is added once said to be another', (
    tester,
  ) async {
    final api = await _pump(
      tester,
      source: GuestImportSource.paste,
      guests: [_guest('g1', 'سالم علي')],
    );
    await tester.enterText(
      find.byKey(const ValueKey('import-paste')).hitTestable().first,
      'سالم علي\nيحيى السنيدار',
    );
    await tester.pumpAndSettle();

    expect(
      find.text('هذا الاسم في القائمة · اضغط إن كان شخصًا آخر'),
      findsOneWidget,
    );
    expect(find.text('موجود من قبل · لا نضيفه مرتين'), findsNothing);
    expect(find.text('أضف ضيف واحد'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('import-line-0')));
    await tester.pumpAndSettle();
    expect(find.text('شخص آخر بالاسم نفسه · سيُضاف'), findsOneWidget);
    expect(find.text('أضف ضيفين'), findsOneWidget);

    await _tapAdd(tester);
    expect(api.sent, [
      (name: 'سالم علي', phone: null),
      (name: 'يحيى السنيدار', phone: null),
    ]);
  });

  // RA-MO-34: one refused line said «لم نتمكن من إضافة الضيوف» over the guests it
  // had added, and adding again added them twice. The added ones stay, the
  // page says what did not go and why, and a retry sends only that one.
  testWidgets(
    'a line the server refuses keeps the others and is the only one retried',
    (tester) async {
      final api = await _pump(
        tester,
        source: GuestImportSource.paste,
        refuseNames: {'يحيى السنيدار'},
      );
      await tester.enterText(
        find.byKey(const ValueKey('import-paste')).hitTestable().first,
        'عبدالله الحمدي 771234567\nيحيى السنيدار 772222222',
      );
      await tester.pumpAndSettle();
      await _tapAdd(tester);

      expect(find.textContaining('أُضيف 1، ولم يُضف 1'), findsOneWidget);
      expect(find.text('قائمة الضيوف'), findsNothing);
      expect(find.text('موجود من قبل · لا نضيفه مرتين'), findsOneWidget);

      api.sent.clear();
      await _tapAdd(tester);
      expect(api.sent, [(name: 'يحيى السنيدار', phone: '+967772222222')]);
    },
  );

  testWidgets('e03 ticks contacts, a whole family at once, never a duplicate', (
    tester,
  ) async {
    ContactPhoneDraft contact(String name, String phone) =>
        ContactPhoneDraft.fromInput(name: name, rawPhone: phone);
    final api = await _pump(
      tester,
      source: GuestImportSource.contacts,
      guests: [_guest('g1', 'صالح', phone: '+967777000002')],
      contacts: [
        contact('عبدالله الحمدي', '777000001'),
        contact('صالح الحمدي', '777000002'),
        contact('محمد الحمدي', '777000003'),
        contact('علي', '777000004'),
      ],
    );

    expect(find.text('آل الحمدي · 3 من جهاتك'), findsOneWidget);
    expect(find.text('الباقون'), findsOneWidget);
    expect(find.text('أضف'), findsOneWidget);

    await tester.tap(find.text('اختر الكل').first);
    await tester.pumpAndSettle();
    expect(find.text('أضف ضيفين'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('import-contact-3')));
    await tester.pumpAndSettle();
    // The duplicate cannot be ticked.
    await tester.tap(find.byKey(const ValueKey('import-contact-1')));
    await tester.pumpAndSettle();
    expect(find.text('أضف 3 ضيوف'), findsOneWidget);

    await _tapAdd(tester);
    expect(api.sent.map((person) => person.name), [
      'عبدالله الحمدي',
      'محمد الحمدي',
      'علي',
    ]);
  });

  // RA-MO-72: a contact with no valid number, whose name is already on the
  // list, was shown held back, and «اختر الكل» added it all the same.
  testWidgets('a same name is ticked one by one, never by «اختر الكل»', (
    tester,
  ) async {
    ContactPhoneDraft contact(String name, String phone) =>
        ContactPhoneDraft.fromInput(name: name, rawPhone: phone);
    final api = await _pump(
      tester,
      source: GuestImportSource.contacts,
      guests: [_guest('g1', 'أحمد علي')],
      contacts: [contact('أحمد علي', '123'), contact('فهد', '777000004')],
    );

    await tester.tap(find.text('اختر الكل').first);
    await tester.pumpAndSettle();
    expect(find.text('أضف ضيف واحد'), findsOneWidget);
    expect(
      find.text('هذا الاسم في القائمة · اضغط إن كان شخصًا آخر'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('import-contact-0')));
    await tester.pumpAndSettle();
    expect(find.text('شخص آخر بالاسم نفسه · سيُضاف'), findsOneWidget);
    expect(find.text('أضف ضيفين'), findsOneWidget);

    await _tapAdd(tester);
    expect(api.sent.map((person) => person.name), ['أحمد علي', 'فهد']);
  });

  testWidgets('e03 says plainly when contacts cannot be read', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 900);
    addTearDown(tester.view.reset);
    final provider = GuestsProvider(_Api(const []));
    var calls = 0;
    await tester.pumpWidget(
      ChangeNotifierProvider<GuestsProvider>.value(
        value: provider,
        child: MaterialApp(
          home: GuestImportScreen(
            weddingPlanId: 'plan-1',
            source: GuestImportSource.contacts,
            confirmAccess: (_) async => true,
            loadContacts: () async {
              calls++;
              throw StateError('no plugin');
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('import-error')), findsOneWidget);
    expect(find.text('لم نتمكن من قراءة جهات الاتصال'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('import-retry')));
    await tester.pumpAndSettle();
    expect(calls, 2);
  });

  // RA-MO-224: refused for good, «أعد المحاولة» asked again for nothing;
  // the page opens the phone's settings, and reads again after.
  testWidgets('e03 sends a lasting refusal to the phone\'s settings', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 900);
    addTearDown(tester.view.reset);
    final provider = GuestsProvider(_Api(const []));
    var reads = 0;
    var settingsOpened = 0;
    await tester.pumpWidget(
      ChangeNotifierProvider<GuestsProvider>.value(
        value: provider,
        child: MaterialApp(
          home: GuestImportScreen(
            weddingPlanId: 'plan-1',
            source: GuestImportSource.contacts,
            confirmAccess: (_) async => true,
            openSettings: () async => settingsOpened++,
            loadContacts: () async {
              reads++;
              throw const ContactPickerException(
                'إذن جهات الاتصال مغلق في جوالك. يُفتح من إعدادات الجوال.',
                needsSettings: true,
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('import-retry')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('import-open-settings')));
    await tester.pumpAndSettle();
    expect(settingsOpened, 1);
    expect(reads, 2);
  });

  // D112 (Q-10): the address book is read only after a yes to the app's
  // own page; «مو الآن» reads nothing and says what else can be done.
  testWidgets('e03 reads no contact before the person agrees', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 900);
    addTearDown(tester.view.reset);
    final provider = GuestsProvider(_Api(const []));
    var reads = 0;
    var agreed = false;
    await tester.pumpWidget(
      ChangeNotifierProvider<GuestsProvider>.value(
        value: provider,
        child: MaterialApp(
          home: GuestImportScreen(
            weddingPlanId: 'plan-1',
            source: GuestImportSource.contacts,
            confirmAccess: (_) async => agreed,
            loadContacts: () async {
              reads++;
              return const [];
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(reads, 0);
    // Changed on purpose (D116): «تقدر تضيف الأسماء…» → said without a verb to the reader, right for a groom or a bride.
    expect(
      find.text('لم نقرأ جهات الاتصال. تُضاف الأسماء بالكتابة أو اللصق.'),
      findsOneWidget,
    );

    agreed = true;
    await tester.tap(find.byKey(const ValueKey('import-retry')));
    await tester.pumpAndSettle();
    expect(reads, 1);
  });
}
