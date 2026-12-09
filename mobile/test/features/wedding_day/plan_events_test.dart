import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/maps/map_tiles.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/offline/offline_contract.dart';
import 'package:aarast_mobile/core/utils/app_clock.dart';
import 'package:aarast_mobile/features/tasks/tasks_api.dart';
import 'package:aarast_mobile/features/wedding_day/data/plan_events_api.dart';
import 'package:aarast_mobile/features/wedding_day/models/plan_event.dart';
import 'package:aarast_mobile/features/wedding_day/providers/plan_events_provider.dart';
import 'package:aarast_mobile/features/wedding_day/screens/plan_events_screen.dart';
import 'package:aarast_mobile/features/wedding_plans/data/wedding_plans_api.dart';
import 'package:aarast_mobile/features/wedding_plans/models/wedding_plan.dart';
import 'package:aarast_mobile/features/wedding_plans/models/wedding_plan_stage.dart';
import 'package:aarast_mobile/features/wedding_plans/providers/dashboard_summary_provider.dart';
import 'package:aarast_mobile/features/wedding_plans/providers/wedding_plans_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../support/facts.dart';
import '../../support/fake_map_tiles.dart';

// D65: b12 «مناسبات عرسك», b13 «تعديل مناسبة», and the week and day the
// home builds from them.

PlanEventsView _view({
  bool canEdit = true,
  String? weddingDay = '2027-01-21',
}) => PlanEventsView.fromJson({
  'weddingPlanId': 'plan-1',
  'canEdit': canEdit,
  'party': 'GROOM',
  'items': [
    {
      'id': 'samra',
      'type': 'SAMRA',
      'date': '2027-01-19',
      'timeSlot': 'AFTER_ISHA',
      'placeLabel': 'الديوان',
    },
    {
      'id': 'maqeel',
      'type': 'MAQEEL',
      'date': '2027-01-20',
      'timeSlot': 'AFTER_DHUHR',
      'placeLabel': 'بيت الوالد',
      'note': 'القات عند صالح',
    },
    {
      'id': null,
      'type': 'WEDDING',
      'date': weddingDay,
      'timeSlot': null,
      'isMain': true,
    },
  ],
  'suggestions': ['AQD', 'LUNCH', 'DINNER', 'CUSTOM'],
});

class _Api extends PlanEventsApi {
  _Api(this.view) : super(ApiClient(tokenProvider: () async => null));

  PlanEventsView view;
  int reads = 0;
  final created = <(PlanEventType, Map<String, dynamic>)>[];
  final updated = <(String, Map<String, dynamic>)>[];

  /// D87: the server is out of reach and the phone has a copy.
  bool serveCopy = false;

  @override
  Future<PlanEventsView> list(String weddingPlanId) async {
    if (serveCopy) OfflineReads.noteCopyServed();
    return _list(weddingPlanId);
  }

  Future<PlanEventsView> _list(String weddingPlanId) async {
    reads++;
    return view;
  }

  @override
  Future<PlanEvent> create(
    String weddingPlanId,
    PlanEventType type,
    PlanEventDraft draft,
  ) async {
    created.add((type, draft.toJson(isMain: type == PlanEventType.wedding)));
    return PlanEvent(id: 'new', type: type);
  }

  /// The phone's copy cannot be written (not the server's answer).
  bool failLocally = false;

  @override
  Future<PlanEvent> update(
    String weddingPlanId,
    PlanEvent event,
    PlanEventDraft draft,
  ) async {
    if (failLocally) throw StateError('disk full');
    updated.add((event.id!, draft.toJson(isMain: event.isMain)));
    return event;
  }

  final removed = <String>[];

  @override
  Future<void> remove(String weddingPlanId, String eventId) async {
    removed.add(eventId);
  }
}

/// What «أجّل العرس» reads behind the wedding's sheet.
class _Client extends ApiClient {
  _Client() : super(tokenProvider: () async => 'token');

  @override
  Future<List<dynamic>> getJsonList(String path) async => const [];
}

class _Tasks extends TaskTimelineApi {
  _Tasks(super.apiClient);

  @override
  Future<List<WeddingTask>> getTasks(String weddingPlanId) async => const [];
}

class _Plans extends WeddingPlansProvider {
  _Plans(super.api);

  @override
  Future<WeddingPlan?> updateWeddingPlan(
    String id,
    Map<String, dynamic> data,
  ) async => WeddingPlan.fromJson({
    'id': id,
    'ownerUserId': 'u1',
    'title': 'عرس محمد',
    'weddingDate': data['weddingDate'],
    'currency': 'YER',
    'status': 'PLANNING',
    'createdAt': '2026-01-01T00:00:00.000Z',
    'updatedAt': '2026-01-01T00:00:00.000Z',
  });
}

class _Dashboard extends DashboardSummaryProvider {
  _Dashboard(WeddingPlansApi api) : super(weddingPlansApi: api);

  @override
  Future<void> loadDashboard(String weddingPlanId, {sharedMember}) async {}
}

Future<void> _pump(
  WidgetTester tester,
  PlanEventsProvider provider, {
  JourneyProfile profile = JourneyProfile.groom,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 1600);
  addTearDown(tester.view.reset);
  final client = _Client();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<PlanEventsProvider>.value(value: provider),
        Provider<ApiClient>.value(value: client),
        Provider<TaskTimelineApi>.value(value: _Tasks(client)),
        ChangeNotifierProvider<WeddingPlansProvider>.value(
          value: _Plans(WeddingPlansApi(client)),
        ),
        ChangeNotifierProvider<DashboardSummaryProvider>.value(
          value: _Dashboard(WeddingPlansApi(client)),
        ),
      ],
      child: MaterialApp(
        home: JourneyProfileScope(
          profile: profile,
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: PlanEventsScreen(weddingPlanId: 'plan-1'),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  // RA-MO-211: the week's moment opens seven days before; its program
  // missed the events of that first day.
  test('the program starts the day the week opens', () {
    final view = PlanEventsView.fromJson({
      'weddingPlanId': 'plan-1',
      'canEdit': true,
      'party': 'GROOM',
      'items': [
        {'id': 'aqd', 'type': 'AQD', 'date': '2027-01-14', 'timeSlot': null},
        {'id': 'lunch', 'type': 'LUNCH', 'date': '2027-01-13'},
      ],
      'suggestions': const [],
    });
    final wedding = DateTime(2027, 1, 21);
    expect(view.weekOf(wedding).map((event) => event.id), ['aqd']);
    expect(
      resolveWeddingPlanStage(wedding, now: DateTime.utc(2027, 1, 14, 9)).stage,
      WeddingPlanStage.finalWeek,
    );
    expect(
      resolveWeddingPlanStage(wedding, now: DateTime.utc(2027, 1, 13, 9)).stage,
      isNot(WeddingPlanStage.finalWeek),
    );
  });

  // RA-MO-353: the week's first day was a local midnight less 7 × 24 hours;
  // across the autumn clock change that is 01:00 of the first day, so the
  // event on it fell out. Run under TZ=Europe/Berlin to see it.
  test('a clock change in the wedding week keeps its first day', () {
    final view = PlanEventsView.fromJson({
      'weddingPlanId': 'plan-1',
      'canEdit': true,
      'items': [
        {'id': 'aqd', 'type': 'AQD', 'date': '2027-10-27'},
        {'id': 'before', 'type': 'LUNCH', 'date': '2027-10-26'},
      ],
      'suggestions': const [],
    });
    expect(view.weekOf(DateTime(2027, 11, 3)).map((event) => event.id), [
      'aqd',
    ]);
  });

  test('the week is the days before the wedding and its day', () {
    final view = _view();
    final wedding = DateTime(2027, 1, 21);
    expect(view.weekOf(wedding).map((event) => event.type), [
      PlanEventType.samra,
      PlanEventType.maqeel,
      PlanEventType.wedding,
    ]);
    expect(view.weekOf(DateTime(2027, 2, 21)), isEmpty);
    expect(view.dayOf(wedding).single.isMain, isTrue);
  });

  test('on the day, the item that started last is «الحين» (b05)', () {
    final program = [
      const PlanEvent(
        id: 'a',
        type: PlanEventType.lunch,
        slot: PlanEventSlot.dhuhr,
      ),
      const PlanEvent(
        id: 'b',
        type: PlanEventType.wedding,
        slot: PlanEventSlot.afterAsr,
      ),
      const PlanEvent(
        id: 'c',
        type: PlanEventType.dinner,
        slot: PlanEventSlot.afterIsha,
      ),
    ];
    expect(programMoments(program, DateTime(2027, 1, 21, 10)), [
      PlanEventMoment.next,
      PlanEventMoment.next,
      PlanEventMoment.next,
    ]);
    expect(programMoments(program, DateTime(2027, 1, 21, 16)), [
      PlanEventMoment.done,
      PlanEventMoment.now,
      PlanEventMoment.next,
    ]);
    expect(programMoments(program, DateTime(2027, 1, 21, 23)), [
      PlanEventMoment.done,
      PlanEventMoment.done,
      PlanEventMoment.now,
    ]);
  });

  test('the wedding is «الزفاف» in his plan and «الزفة» in hers', () {
    expect(PlanEventType.wedding.label(JourneyProfile.groom), 'الزفاف');
    expect(PlanEventType.wedding.label(JourneyProfile.bride), 'الزفة');
    expect(PlanEventType.nashma.label(JourneyProfile.bride), 'النسمة');
  });

  test('b13 sends every field; the wedding never sends a day', () {
    final draft = PlanEventDraft(
      date: DateTime(2027, 1, 20),
      slot: PlanEventSlot.afterAsr,
      exactTime: '16:00',
      placeLabel: ' بيت الوالد ',
      responsibleName: '',
    );
    expect(draft.toJson(isMain: false), {
      'title': null,
      'date': '2027-01-20',
      'timeSlot': 'AFTER_ASR',
      'exactTime': null,
      'placeLabel': 'بيت الوالد',
      'responsibleName': null,
      'note': null,
    });
    expect(draft.toJson(isMain: true).containsKey('date'), isFalse);
  });

  testWidgets('b12 lists the events with their tags and the suggestions', (
    tester,
  ) async {
    final provider = PlanEventsProvider(api: _Api(_view()));
    await _pump(tester, provider);

    expect(find.text('مناسبات عرسك'), findsOneWidget);
    expect(
      find.text('ما كان في آخر أسبوع قبل العرس يظهر في برنامجه'),
      findsOneWidget,
    );
    expect(find.text('السمرة'), findsOneWidget);
    expect(find.text(facts('الثلاثاء 19 يناير · بعد العشاء')), findsOneWidget);
    expect(find.text('الديوان'), findsOneWidget);
    expect(find.text('القات عند صالح'), findsOneWidget);
    expect(find.text('الزفاف'), findsOneWidget);
    expect(find.text('المناسبة الرئيسية'), findsOneWidget);
    expect(find.text('اقتراحات'), findsOneWidget);
    expect(find.text('عقد القران'), findsOneWidget);
    expect(find.text('مناسبة أخرى'), findsOneWidget);
    expect(find.byTooltip('تعديل السمرة'), findsOneWidget);
  });

  testWidgets('Q-58: a bride is offered her henna night and «الصبحية»', (
    tester,
  ) async {
    final view = PlanEventsView.fromJson({
      'weddingPlanId': 'plan-1',
      'canEdit': true,
      'party': 'BRIDE',
      'items': const [],
      'suggestions': [
        'HENNA',
        'HAFLA',
        'NASHMA',
        'AQD',
        'LUNCH',
        'DINNER',
        'SUBHIYA',
        'CUSTOM',
      ],
    });
    expect(view.suggestions.take(1), [PlanEventType.henna]);
    expect(view.suggestions, contains(PlanEventType.subhiya));
    await _pump(tester, PlanEventsProvider(api: _Api(view)));

    expect(
      find.byKey(const ValueKey('plan-event-suggest-HENNA')),
      findsOneWidget,
    );
    expect(find.text('الحناء'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('plan-event-suggest-SUBHIYA')),
      findsOneWidget,
    );
    expect(find.text('الصبحية'), findsOneWidget);
  });

  testWidgets('D91: an old copy of the events says so', (tester) async {
    final api = _Api(_view())..serveCopy = true;
    final provider = PlanEventsProvider(api: api);
    await _pump(tester, provider);

    expect(
      find.byKey(const ValueKey('journey-list-notice-offline')),
      findsOneWidget,
    );
    expect(
      find.text('آخر نسخة محفوظة · تغييراتك تُحفظ في جوالك'),
      findsOneWidget,
    );
  });

  testWidgets('a member who only follows reads them without a control (D52)', (
    tester,
  ) async {
    final provider = PlanEventsProvider(api: _Api(_view(canEdit: false)));
    await _pump(tester, provider);

    expect(find.text('السمرة'), findsOneWidget);
    expect(find.text('اقتراحات'), findsNothing);
    expect(find.byTooltip('تعديل السمرة'), findsNothing);
  });

  // RA-MO-208: a failure that is not the server's answer left the save
  // button turning for good.
  testWidgets('a save that fails on the phone stops and says so', (
    tester,
  ) async {
    final api = _Api(_view())..failLocally = true;
    await _pump(tester, PlanEventsProvider(api: api));

    await tester.tap(find.byTooltip('تعديل المقيل'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('plan-event-slot-AFTER_ASR')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('plan-event-save')));
    await tester.pumpAndSettle();

    expect(find.text('لم تُحفظ المناسبة. أعد المحاولة.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('b13 saves an edit with its time and place', (tester) async {
    final api = _Api(_view());
    final provider = PlanEventsProvider(api: api);
    await _pump(tester, provider);

    await tester.tap(find.byTooltip('تعديل المقيل'));
    await tester.pumpAndSettle();
    // Changed on purpose (D116): «يظهر في برنامج الأسبوع ويوم العرس» → the sheet says its day and place reach its guests.
    expect(find.text('موعدها ومكانها يصلان ضيوفها مع الدعوة'), findsOneWidget);
    expect(find.text('الأربعاء 20'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('plan-event-slot-AFTER_ASR')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('plan-event-save')));
    await tester.pumpAndSettle();

    expect(api.updated.single.$1, 'maqeel');
    expect(api.updated.single.$2['timeSlot'], 'AFTER_ASR');
    expect(api.updated.single.$2['date'], '2027-01-20');
    expect(api.updated.single.$2['note'], 'القات عند صالح');
  });

  // D181 (L2): with map tiles in the build, b13 picks the occasion's place
  // on the map beside the pasted link and the address it keeps (D116); the
  // picked place is saved with the event and the link says it comes second.
  testWidgets('b13 picks the place on the map and saves it with the event', (
    tester,
  ) async {
    AarastMapTiles.urlOverride = 'https://tiles.example.test/{z}/{x}/{y}.png';
    AarastMapTiles.tileProviderOverride = FakeMapTiles();
    addTearDown(AarastMapTiles.resetForTest);
    final api = _Api(_view());
    final provider = PlanEventsProvider(api: api);
    await _pump(tester, provider);

    await tester.tap(find.byTooltip('تعديل المقيل'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('event-map-url')), findsOneWidget);
    expect(find.byKey(const ValueKey('event-address')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('map-pin-field')));
    await tester.tap(find.byKey(const ValueKey('map-pin-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('map-pin-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('محدد على الخريطة'), findsOneWidget);
    expect(
      find.text('الموقع المحدد على الخريطة يصل بدل هذا الرابط.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('plan-event-save')));
    await tester.pumpAndSettle();

    final sent = api.updated.single.$2;
    expect(sent['latitude'], '15.369445');
    expect(sent['longitude'], '44.191006');
    expect(sent.containsKey('mapUrl'), isTrue);
    expect(sent.containsKey('address'), isTrue);
  });

  testWidgets('without map tiles b13 keeps its link and address alone', (
    tester,
  ) async {
    final api = _Api(_view());
    final provider = PlanEventsProvider(api: api);
    await _pump(tester, provider);

    await tester.tap(find.byTooltip('تعديل المقيل'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('map-pin-field')), findsNothing);
    expect(find.byKey(const ValueKey('event-map-url')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a new custom event asks for its name first', (tester) async {
    final api = _Api(_view());
    final provider = PlanEventsProvider(api: api);
    await _pump(tester, provider);

    await tester.tap(find.byKey(const ValueKey('plan-event-suggest-CUSTOM')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('plan-event-save')));
    await tester.pumpAndSettle();
    expect(find.text('اكتب اسم المناسبة'), findsOneWidget);
    expect(api.created, isEmpty);

    await tester.enterText(find.byType(TextField).first, 'الحناء');
    await tester.tap(find.byKey(const ValueKey('plan-event-save')));
    await tester.pumpAndSettle();
    expect(api.created.single.$1, PlanEventType.custom);
    expect(api.created.single.$2['title'], 'الحناء');
  });

  // RA-MO-190: an event went at the first tap of «احذف المناسبة», with its
  // place and its note and nothing to take it back. The first tap asks.
  testWidgets('an event is deleted on the second tap, not the first', (
    tester,
  ) async {
    final api = _Api(_view());
    final provider = PlanEventsProvider(api: api);
    await _pump(tester, provider);

    await tester.tap(find.byTooltip('تعديل المقيل'));
    await tester.pumpAndSettle();
    final remove = find.byKey(const ValueKey('plan-event-remove'));
    await tester.ensureVisible(remove);
    expect(find.text('احذف المناسبة'), findsOneWidget);

    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(api.removed, isEmpty);
    expect(
      find.text('تُحذف بمكانها وملاحظتها. اضغط مرة أخرى للتأكيد'),
      findsOneWidget,
    );

    await tester.ensureVisible(remove);
    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(api.removed, ['maqeel']);
  });

  testWidgets('the wedding day is the plan date and is not picked here', (
    tester,
  ) async {
    final provider = PlanEventsProvider(api: _Api(_view()));
    await _pump(tester, provider);

    await tester.tap(find.byTooltip('تعديل الزفاف'));
    await tester.pumpAndSettle();
    expect(find.text('يتغير من «تأجيل العرس»'), findsOneWidget);
    expect(find.text('احذف المناسبة'), findsNothing);
  });

  // RA-MO-196: a plan with no day sent its wedding to «أجّل العرس», which
  // moves a day and sets none; its first is set in «بيانات الخطة».
  testWidgets('a plan with no day yet is told where its first is set', (
    tester,
  ) async {
    final provider = PlanEventsProvider(api: _Api(_view(weddingDay: null)));
    await _pump(tester, provider);
    // Its day, not «اليوم» (today), is what is not set yet.
    expect(find.textContaining('يومها لم يُحدَّد بعد'), findsWidgets);
    expect(find.textContaining('اليوم لم يُحدَّد'), findsNothing);

    await tester.tap(find.byTooltip('تعديل الزفاف'));
    await tester.pumpAndSettle();
    expect(find.text('يُحدَّد من «بيانات الخطة»'), findsOneWidget);
    expect(find.text('يتغير من «تأجيل العرس»'), findsNothing);
  });

  testWidgets('the wedding day opens «أجّل العرس», and the list follows it', (
    tester,
  ) async {
    pinAppClock(DateTime(2026, 11, 1, 10));
    addTearDown(resetAppClock);
    final api = _Api(_view());
    await _pump(tester, PlanEventsProvider(api: api));
    final readsBefore = api.reads;

    await tester.tap(find.byTooltip('تعديل الزفاف'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('plan-event-main-day')));
    await tester.pumpAndSettle();

    expect(find.text('تأجيل العرس'), findsOneWidget);
    expect(find.byKey(const ValueKey('plan-event-save')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('postpone-new-day')));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '04/15/2027');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('postpone-apply')));
    await tester.pumpAndSettle();

    expect(find.text('تأجيل العرس'), findsNothing);
    expect(api.reads, readsBefore + 1);
  });
}
