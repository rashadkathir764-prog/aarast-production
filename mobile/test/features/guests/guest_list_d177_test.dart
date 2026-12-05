import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/phone/phone_number_utils.dart';
import 'package:aarast_mobile/core/utils/facts_line.dart';
import 'package:aarast_mobile/features/guests/data/guests_api.dart';
import 'package:aarast_mobile/features/guests/models/guest.dart';
import 'package:aarast_mobile/features/guests/providers/guests_provider.dart';
import 'package:aarast_mobile/features/guests/screens/guest_list_screen.dart';
import 'package:aarast_mobile/features/wedding_day/data/plan_events_api.dart';
import 'package:aarast_mobile/features/wedding_day/models/plan_event.dart';
import 'package:aarast_mobile/features/wedding_day/providers/plan_events_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../support/preview_fonts.dart';

/// The row's line as the screen writes it: the group, then the number as
/// the app shows a number in Arabic text.
String _line(String group, String phone) =>
    factsLine([group, PhoneNumberUtils.directionalDisplay(phone)!]);

// D177 (Rashad 2026-12-05, «معتمد»): the guests tab. The header is
// «الضيوف» and a white search field that says the count; the hero is the
// home's, its tag beside the figure; «المناسبات» and «بطاقة الدعوة» are two
// small cards side by side (one under the other when a title no longer fits
// its line); «خيارات الإرسال» under them; then «الأشخاص (n) | المجموعات
// (n)», the groups tab taking the place of «حسب المجموعة». A guest's row
// says the group and the number, and its state goes under the line when the
// row is narrow.

const _plan = 'plan-1';

GuestToldOccasion _told() => GuestToldOccasion(
  planEventId: 'wedding-1',
  version: 1,
  at: DateTime(2026, 11, 2),
);

Guest _guest(
  String id,
  String name, {
  String status = 'INVITED',
  String? group,
  String? phone = '0771234567',
  bool told = true,
}) => Guest(
  id: id,
  weddingPlanId: _plan,
  name: name,
  phone: phone,
  side: 'GROOM',
  status: status,
  attendanceStatus: switch (status) {
    'CONFIRMED' => 'CONFIRMED',
    'DECLINED' => 'DECLINED',
    _ => 'PENDING',
  },
  invitationStatus: told ? 'SENT' : 'NOT_SENT',
  seatsCount: 1,
  groupId: group,
  told: told ? [_told()] : const [],
  createdAt: DateTime(2026, 10, 1),
  updatedAt: DateTime(2026, 10, 1),
);

/// The drawing's five, and Faisal who declined: the state the server keeps
/// stays on the screen.
final _five = [
  _guest('a', 'أحمد محمد الحيمي', status: 'CONFIRMED', group: 'friends'),
  _guest('b', 'خالد علي المقطري', group: 'work', phone: '0733112233'),
  _guest('c', 'صالح عبدالله عبيد', group: 'family', phone: '0770987654'),
  _guest(
    'd',
    'فيصل أحمد باوزير',
    status: 'DECLINED',
    group: 'family',
    phone: '0711445566',
  ),
  _guest('e', 'محمد سعيد الشرفي', phone: '0700111222', told: false),
];

const _groups = [
  GuestGroup(id: 'friends', weddingPlanId: _plan, name: 'الأصدقاء'),
  GuestGroup(id: 'work', weddingPlanId: _plan, name: 'زملاء العمل'),
  GuestGroup(id: 'family', weddingPlanId: _plan, name: 'الأهل'),
];

class _Api extends GuestsApi {
  _Api(this.guests) : super(ApiClient(tokenProvider: () async => null));

  final List<Guest> guests;

  @override
  Future<List<Guest>> getGuests(String weddingPlanId) async => guests;

  @override
  Future<List<GuestGroup>> getGroups(String weddingPlanId) async => _groups;

  @override
  Future<GuestSummary> getSummary({
    required String weddingPlanId,
    List<Guest>? localGuests,
    List<GuestGroup>? localGroups,
  }) async => GuestSummary.fromGuests(
    weddingPlanId: weddingPlanId,
    guests: guests,
    groups: _groups,
  );
}

class _Events extends PlanEventsProvider {
  _Events()
    : super(api: PlanEventsApi(ApiClient(tokenProvider: () async => null)));

  @override
  PlanEventsView? viewOf(String weddingPlanId) => PlanEventsView(
    weddingPlanId: weddingPlanId,
    canEdit: true,
    items: const [PlanEvent(id: 'wedding-1', type: PlanEventType.wedding)],
    suggestions: const [],
  );

  @override
  Future<void> load(String weddingPlanId) async {}
}

Future<void> _pump(
  WidgetTester tester, {
  double width = 400,
  double scale = 1,
  List<Guest>? guests,
  JourneyProfile profile = JourneyProfile.groom,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 2400);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
  final api = _Api(guests ?? _five);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<GuestsApi>.value(value: api),
        ChangeNotifierProvider<GuestsProvider>(
          create: (_) => GuestsProvider(api),
        ),
        ChangeNotifierProvider<PlanEventsProvider>(create: (_) => _Events()),
      ],
      child: MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: JourneyProfileScope(
            profile: profile,
            child: const GuestListScreen(
              weddingPlanId: _plan,
              showHeaderAdd: false,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Rect _rect(WidgetTester tester, Finder finder) => tester.getRect(finder);
Finder _key(String key) => find.byKey(ValueKey(key));

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(_key(key));
  await tester.tap(_key(key));
  await tester.pumpAndSettle();
}

const _sizes = [(320.0, 1.3), (360.0, 1.3), (400.0, 1.15), (400.0, 1.0)];

void main() {
  // The app's own fonts: whether a title fits its line, and a state beside
  // a name, are measured in them.
  setUpAll(loadPreviewAppFonts);

  group('G1: the header', () {
    for (final (width, scale) in _sizes) {
      testWidgets(
        '«الضيوف» and a search field with the count at $width·$scale',
        (tester) async {
          await _pump(tester, width: width, scale: scale);
          final title = _rect(tester, find.text('الضيوف'));
          final field = _rect(tester, _key('guests-search'));
          // On the title's line, at its far side, touched in 48.
          expect(field.center.dy, closeTo(title.center.dy, 8));
          expect(field.right, lessThan(title.left));
          expect(field.height, greaterThanOrEqualTo(AarastV3Size.touch));
          expect(
            find.descendant(
              of: _key('guests-search'),
              matching: find.text('5 ضيوف'),
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('the field opens the search', (tester) async {
      await _pump(tester);
      await _tap(tester, 'guests-search');
      expect(_key('guests-search-field'), findsOneWidget);
    });

    testWidgets('no field before the first guest', (tester) async {
      await _pump(tester, guests: const []);
      expect(_key('guests-search'), findsNothing);
    });
  });

  group('G2: the tag beside the figure', () {
    for (final (width, scale) in _sizes) {
      testWidgets('at $width·$scale', (tester) async {
        await _pump(tester, width: width, scale: scale);
        final tag = _rect(tester, _key('guests-send-new'));
        final figure = _rect(tester, _key('plan-hero-figure'));
        expect(tag.center.dy, greaterThan(figure.top));
        expect(tag.center.dy, lessThan(figure.bottom));
      });
    }
  });

  group('G3, G4, G6, G11: the two cards', () {
    testWidgets('side by side on a wide phone, «خيارات الإرسال» under them', (
      tester,
    ) async {
      await _pump(tester, width: 400, scale: 1);
      final occasions = _rect(tester, _key('guests-occasions-door'));
      final card = _rect(tester, _key('guests-invite-card'));
      expect(occasions.top, card.top);
      expect(occasions.height, card.height);
      // «المناسبات» first, on the reading side.
      expect(occasions.left, greaterThan(card.right));
      expect(find.text('العرس، غداء أو سمرة'), findsOneWidget);
      expect(find.text('تعديل التصميم والنص'), findsOneWidget);
      expect(
        _rect(tester, _key('guests-send-all-options')).top,
        greaterThanOrEqualTo(card.bottom),
      );
      expect(
        _rect(tester, _key('guests-summary')).bottom,
        lessThanOrEqualTo(card.top),
      );
    });

    for (final (width, scale) in _sizes) {
      testWidgets('each title is one line at $width·$scale', (tester) async {
        await _pump(tester, width: width, scale: scale);
        // «المناسبات» is one word: it cannot wrap.
        expect(
          tester.getSize(find.text('بطاقة الدعوة')).height,
          tester.getSize(find.text('المناسبات')).height,
        );
        final occasions = _rect(tester, _key('guests-occasions-door'));
        final card = _rect(tester, _key('guests-invite-card'));
        final stacked = card.top >= occasions.bottom;
        final side = occasions.top == card.top;
        expect(stacked || side, isTrue);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('one under the other at 320·1.3', (tester) async {
      await _pump(tester, width: 320, scale: 1.3);
      final occasions = _rect(tester, _key('guests-occasions-door'));
      final card = _rect(tester, _key('guests-invite-card'));
      expect(card.top, greaterThanOrEqualTo(occasions.bottom));
      expect(card.width, occasions.width);
    });

    testWidgets("a bride's occasions keep her plan's word", (tester) async {
      await _pump(tester, profile: JourneyProfile.bride);
      expect(find.text('العرس، غداء أو حفلة'), findsOneWidget);
      expect(find.textContaining('سمرة'), findsNothing);
    });
  });

  group('G7: people and groups', () {
    testWidgets('two tabs; the people first, with today\'s filters', (
      tester,
    ) async {
      await _pump(tester);
      expect(
        find.descendant(
          of: _key('guests-tab-people'),
          matching: find.text('الأشخاص (5)'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _key('guests-tab-groups'),
          matching: find.text('المجموعات (3)'),
        ),
        findsOneWidget,
      );
      expect(find.text('حسب المجموعة'), findsNothing);
      // Every guest is a row; the groups wait in their tab.
      for (final id in ['a', 'b', 'c', 'd', 'e']) {
        expect(_key('guest-row-$id'), findsOneWidget);
      }
      expect(_key('guest-group-all'), findsNothing);
      for (final filter in ['all', 'confirmed', 'pending', 'declined']) {
        expect(_key('guest-filter-$filter'), findsOneWidget);
      }

      // «اعتذروا» narrows to Faisal, who reads «اعتذر».
      await _tap(tester, 'guest-filter-declined');
      expect(_key('guest-row-d'), findsOneWidget);
      expect(_key('guest-row-a'), findsNothing);
      expect(
        find.descendant(of: _key('guest-row-d'), matching: find.text('اعتذر')),
        findsOneWidget,
      );
    });

    testWidgets('the groups tab lists the groups, «1 من 1», and opens one', (
      tester,
    ) async {
      await _pump(tester);
      await _tap(tester, 'guests-tab-groups');
      expect(_key('guest-row-a'), findsNothing);
      expect(_key('guest-group-all'), findsOneWidget);
      // UI-02: one form for a share, «من».
      expect(
        find.descendant(
          of: _key('guest-group-friends'),
          matching: find.text('1 من 1'),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('1/1'), findsNothing);
      expect(_key('guests-groups-manage'), findsOneWidget);

      await _tap(tester, 'guest-group-family');
      expect(_key('guest-group-back'), findsOneWidget);
      expect(_key('guest-row-c'), findsOneWidget);
      expect(_key('guest-row-a'), findsNothing);
    });
  });

  group('G9, G10: a guest row', () {
    testWidgets('the group and the number under the name', (tester) async {
      await _pump(tester);
      expect(
        find.descendant(
          of: _key('guest-row-a'),
          matching: find.text(_line('المجموعة: الأصدقاء', '0771234567')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: _key('guest-row-e'),
          matching: find.text(_line('بدون مجموعة', '0700111222')),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the state beside the name on a wide row', (tester) async {
      await _pump(tester, width: 400, scale: 1);
      final name = _rect(tester, find.text('أحمد محمد الحيمي'));
      final state = _rect(
        tester,
        find.descendant(of: _key('guest-row-a'), matching: find.text('أكّد')),
      );
      expect(state.right, lessThan(name.left));
      expect(state.top, lessThan(name.bottom));
    });

    testWidgets('the state under the line on a narrow row', (tester) async {
      await _pump(tester, width: 360, scale: 1.3);
      final line = _rect(
        tester,
        find.text(_line('المجموعة: الأصدقاء', '0771234567')),
      );
      final state = _rect(
        tester,
        find.descendant(of: _key('guest-row-a'), matching: find.text('أكّد')),
      );
      expect(state.top, greaterThanOrEqualTo(line.bottom));
      expect(tester.takeException(), isNull);
    });
  });
}
