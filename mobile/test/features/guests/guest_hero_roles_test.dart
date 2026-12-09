import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/features/guests/data/guests_api.dart';
import 'package:aarast_mobile/features/guests/models/guest.dart';
import 'package:aarast_mobile/features/guests/providers/guests_provider.dart';
import 'package:aarast_mobile/features/guests/screens/guest_list_screen.dart';
import 'package:aarast_mobile/features/guests/screens/participant_guests_screen.dart';
import 'package:aarast_mobile/features/guests/utils/guest_plan_events.dart';
import 'package:aarast_mobile/features/wedding_day/data/plan_events_api.dart';
import 'package:aarast_mobile/features/wedding_day/models/plan_event.dart';
import 'package:aarast_mobile/features/wedding_day/providers/plan_events_provider.dart';
import 'package:aarast_mobile/features/wedding_plans/data/wedding_plans_api.dart';
import 'package:aarast_mobile/features/wedding_plans/models/plan_read_view.dart';
import 'package:aarast_mobile/features/wedding_plans/providers/plan_read_view_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../support/app_route_table.dart';
import '../../support/facts.dart';

// NEW-969: the same plan's guests read «2 لم يردّوا · 2 بلا دعوة» on the
// owner's hero and «4 لم يؤكدوا بعد» on the participant's. The read view
// now carries the wedding's counts as the guests tab counts them (D116),
// and the participant's hero says them in the owner's words.

const _plan = 'plan-1';

/// The wedding moved once: version 2.
const _wedding = PlanEvent(
  id: 'wedding-1',
  type: PlanEventType.wedding,
  version: 2,
);

GuestToldOccasion _told(int version) => GuestToldOccasion(
  planEventId: 'wedding-1',
  version: version,
  at: DateTime(2026, 11, 2),
);

Guest _guest(
  String id,
  String attendance, {
  List<GuestToldOccasion> told = const [],
}) => Guest(
  id: id,
  weddingPlanId: _plan,
  name: 'ضيف $id',
  phone: '+967777000111',
  side: 'GROOM',
  status: attendance == 'CONFIRMED' ? 'CONFIRMED' : 'INVITED',
  attendanceStatus: attendance,
  invitationStatus: told.isEmpty ? 'NOT_SENT' : 'SENT',
  seatsCount: 1,
  weddingAnsweredVersion: attendance == 'PENDING' ? null : 2,
  told: told,
  createdAt: DateTime(2026, 10, 1),
  updatedAt: DateTime(2026, 10, 1),
);

/// One confirmed, one declined, two told of the wedding as it is and
/// silent, one told of the old day and silent, two never told.
final _guests = [
  _guest('a', 'CONFIRMED', told: [_told(2)]),
  _guest('b', 'DECLINED', told: [_told(2)]),
  _guest('c', 'PENDING', told: [_told(2)]),
  _guest('d', 'PENDING', told: [_told(2)]),
  _guest('e', 'PENDING', told: [_told(1)]),
  _guest('f', 'PENDING'),
  _guest('g', 'PENDING'),
];

class _Api extends GuestsApi {
  _Api() : super(ApiClient(tokenProvider: () async => null));

  @override
  Future<List<Guest>> getGuests(String weddingPlanId) async => _guests;

  @override
  Future<List<GuestGroup>> getGroups(String weddingPlanId) async => const [];

  @override
  Future<GuestSummary> getSummary({
    required String weddingPlanId,
    List<Guest>? localGuests,
    List<GuestGroup>? localGroups,
  }) async => GuestSummary.fromGuests(
    weddingPlanId: weddingPlanId,
    guests: _guests,
    groups: const [],
  );
}

class _Events extends PlanEventsProvider {
  _Events()
    : super(api: PlanEventsApi(ApiClient(tokenProvider: () async => null)));

  @override
  PlanEventsView? viewOf(String weddingPlanId) => PlanEventsView(
    weddingPlanId: weddingPlanId,
    canEdit: true,
    items: const [_wedding],
    suggestions: const [],
  );

  @override
  Future<void> load(String weddingPlanId) async {}
}

class _View extends PlanReadViewProvider {
  _View(this.view)
    : super(
        weddingPlansApi: WeddingPlansApi(
          ApiClient(tokenProvider: () async => null),
        ),
      );

  final PlanReadView view;

  @override
  PlanReadView? viewOf(String weddingPlanId) => view;

  @override
  Future<void> load(String weddingPlanId) async {}
}

/// The read view as the server sends it for [_guests]: `pending` is every
/// guest without a reply; [split] adds the wedding's counts (NEW-969).
PlanReadView _readView({bool split = true}) {
  final counts = occasionCountsOf(
    _guests,
    planOccasions(const [_wedding], _plan),
    _plan,
    occasionKey(_wedding, _plan),
  );
  return PlanReadView.fromJson({
    'weddingPlanId': _plan,
    'tasks': {'items': const [], 'total': 0, 'done': 0},
    'guests': {
      'total': 7,
      'confirmed': 1,
      'pending': 5,
      'declined': 1,
      if (split) 'unanswered': counts.unanswered,
      if (split) 'notTold': counts.notTold,
      'items': [
        for (final guest in _guests)
          {
            'id': guest.id,
            'name': guest.name,
            'attendanceStatus': guest.attendanceStatus,
          },
      ],
    },
    'bookings': const {'items': []},
  });
}

void _phone(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 1400);
  addTearDown(tester.view.reset);
}

/// The owner's hero: its title and the line under it.
Future<(String, String)> _ownerHero(
  WidgetTester tester,
  JourneyProfile profile,
) async {
  _phone(tester);
  final router = GoRouter(
    initialLocation: '/wedding-plans/$_plan/guests',
    routes: [
      GoRoute(
        path: appRoute('/wedding-plans/:id/guests'),
        builder: (_, state) =>
            GuestListScreen(weddingPlanId: state.pathParameters['id']!),
      ),
    ],
  );
  addTearDown(router.dispose);
  final api = _Api();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<GuestsApi>.value(value: api),
        ChangeNotifierProvider<GuestsProvider>(
          create: (_) => GuestsProvider(api),
        ),
        ChangeNotifierProvider<PlanEventsProvider>(create: (_) => _Events()),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: JourneyProfileScope(profile: profile, child: child!),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final hero = find.byKey(const ValueKey('guests-summary'));
  expect(hero, findsOneWidget);
  final parts = tester
      .widget<Text>(find.byKey(const ValueKey('guests-summary-parts')))
      .data!;
  return (_heroTitle(tester, hero), parts);
}

/// The participant's hero for [view]: its title and the line under it.
Future<Finder> _participantHero(
  WidgetTester tester,
  JourneyProfile profile,
  PlanReadView view,
) async {
  _phone(tester);
  await tester.pumpWidget(
    ChangeNotifierProvider<PlanReadViewProvider>.value(
      value: _View(view),
      child: MaterialApp(
        home: JourneyProfileScope(
          profile: profile,
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: ParticipantGuestsScreen(
              weddingPlanId: _plan,
              ownerWord: 'العريس',
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final hero = find.byKey(const ValueKey('participant-guests-hero'));
  expect(hero, findsOneWidget);
  return hero;
}

String _heroTitle(WidgetTester tester, Finder hero) => tester
    .widgetList<Text>(find.descendant(of: hero, matching: find.byType(Text)))
    .map((text) => text.data ?? '')
    .firstWhere((text) => text.contains(' من '));

void main() {
  for (final (profile, title, parts) in [
    (JourneyProfile.groom, 'أكّد من 7', '3 لم يردّوا · 1 اعتذر · 2 بلا دعوة'),
    (JourneyProfile.bride, 'أكّدت من 7', '3 لم يرددن · 1 اعتذرت · 2 بلا دعوة'),
  ]) {
    testWidgets(
      'NEW-969: the owner and a participant read the same guests in the same '
      'words (${profile.isBride ? 'bride' : 'groom'})',
      (tester) async {
        final (ownerTitle, ownerParts) = await _ownerHero(tester, profile);
        expect(ownerTitle, title);
        // The owner's line: who did not answer, who declined, who was never
        // told, each verb agreeing with its count.
        expect(ownerParts, facts(parts));

        final hero = await _participantHero(tester, profile, _readView());
        expect(_heroTitle(tester, hero), ownerTitle);
        expect(
          find.descendant(of: hero, matching: find.text(ownerParts)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: hero, matching: find.textContaining('لم يؤكد')),
          findsNothing,
        );
      },
    );
  }

  testWidgets(
    'NEW-969: a read view without the split (an older server, the kept copy) '
    'says what it can',
    (tester) async {
      final hero = await _participantHero(
        tester,
        JourneyProfile.groom,
        _readView(split: false),
      );
      expect(
        find.descendant(
          of: hero,
          matching: find.text(facts('5 لم يؤكدوا بعد · 1 اعتذر')),
        ),
        findsOneWidget,
      );
    },
  );
}
