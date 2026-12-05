import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/phone/phone_number_utils.dart';
import 'package:aarast_mobile/features/guests/data/guests_api.dart';
import 'package:aarast_mobile/features/guests/models/guest.dart';
import 'package:aarast_mobile/features/guests/providers/guests_provider.dart';
import 'package:aarast_mobile/features/guests/screens/guest_list_screen.dart';
import 'package:aarast_mobile/features/wedding_day/data/plan_events_api.dart';
import 'package:aarast_mobile/features/wedding_day/models/plan_event.dart';
import 'package:aarast_mobile/features/wedding_day/providers/plan_events_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../support/preview_fonts.dart';

/// The number as a row shows it, on its own left-to-right line.
String _phone(String phone) => PhoneNumberUtils.display(phone)!;

/// The lines [text] is drawn on.
int _linesOf(WidgetTester tester, Finder text) {
  final paragraph = tester.renderObject<RenderParagraph>(
    find.descendant(of: text, matching: find.byType(RichText), matchRoot: true),
  );
  final length = paragraph.text.toPlainText().length;
  final tops =
      paragraph
          .getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: length),
          )
          .map((box) => box.top)
          .toList()
        ..sort();
  var lines = tops.isEmpty ? 0 : 1;
  for (var i = 1; i < tops.length; i++) {
    if (tops[i] - tops[i - 1] > 4) lines++;
  }
  return lines;
}

/// The words of a row's line before its number (the group, a flag).
Finder _facts(String id) => find.descendant(
  of: _key('guest-row-facts-$id'),
  matching: find.byType(Text),
);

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
  _Api(this.guests, {this.card = const InvitationCard()})
    : super(ApiClient(tokenProvider: () async => null));

  final List<Guest> guests;
  final InvitationCard card;

  @override
  Future<InvitationCard> getInvitationCard(String weddingPlanId) async => card;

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
  _Events(this.wedding)
    : super(api: PlanEventsApi(ApiClient(tokenProvider: () async => null)));

  final PlanEvent wedding;

  @override
  PlanEventsView? viewOf(String weddingPlanId) => PlanEventsView(
    weddingPlanId: weddingPlanId,
    canEdit: true,
    items: [wedding],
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
  InvitationCard card = const InvitationCard(),
  PlanEvent wedding = const PlanEvent(
    id: 'wedding-1',
    type: PlanEventType.wedding,
  ),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 2400);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
  final api = _Api(guests ?? _five, card: card);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<GuestsApi>.value(value: api),
        ChangeNotifierProvider<GuestsProvider>(
          create: (_) => GuestsProvider(api),
        ),
        ChangeNotifierProvider<PlanEventsProvider>(
          create: (_) => _Events(wedding),
        ),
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
        // The coordinator's review (2026-12-05): the tag takes what the
        // figure and its short words leave, so it reads in two lines at
        // most, one where it fits; never four short ones.
        final label = find.descendant(
          of: _key('guests-send-new'),
          matching: find.textContaining('أرسل الدعوة'),
        );
        expect(
          _linesOf(tester, label),
          lessThanOrEqualTo(scale == 1.0 ? 1 : 2),
          reason: '$width·$scale',
        );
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

    // G5 (D184 (3), Rashad 2026-12-05): «جاهزة ✓» on the card's edge once
    // its text is whole (who invites, the wedding's day and place),
    // whatever its design: the default design counts.
    const host = InvitationCard(hostLine: 'أحمد وأهله');
    final placed = PlanEvent(
      id: 'wedding-1',
      type: PlanEventType.wedding,
      date: DateTime(2027, 3, 4),
      placeLabel: 'قاعة السعيد',
    );

    for (final (width, scale) in _sizes) {
      testWidgets('«جاهزة ✓» on the card\'s edge at $width·$scale', (
        tester,
      ) async {
        await _pump(
          tester,
          width: width,
          scale: scale,
          card: host,
          wedding: placed,
        );
        final badge = _key('guests-invite-card-ready');
        expect(
          find.descendant(of: badge, matching: find.text('جاهزة')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: badge, matching: find.byIcon(LucideIcons.check)),
          findsOneWidget,
        );
        final card = _rect(tester, _key('guests-invite-card'));
        final edge = _rect(tester, badge);
        // Centred on the card's lower edge, within its width.
        expect(edge.center.dy, closeTo(card.bottom, 2));
        expect(edge.center.dx, closeTo(card.center.dx, 1));
        expect(edge.width, lessThan(card.width));
        // Nothing under it is covered.
        expect(
          _rect(tester, _key('guests-send-all-options')).top,
          greaterThanOrEqualTo(edge.bottom),
        );
        // A status colour: the green of «أكّد الحضور».
        final word = tester.widget<Text>(
          find.descendant(of: badge, matching: find.text('جاهزة')),
        );
        expect(word.style?.color, AarastV3Color.mint);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('read aloud with the card', (tester) async {
      await _pump(tester, card: host, wedding: placed);
      expect(
        tester.getSemantics(_key('guests-invite-card')).label,
        contains('جاهزة'),
      );
    });

    testWidgets('no «جاهزة» without who invites', (tester) async {
      await _pump(tester, wedding: placed);
      expect(_key('guests-invite-card-ready'), findsNothing);
    });

    testWidgets('no «جاهزة» without the wedding\'s place', (tester) async {
      await _pump(
        tester,
        card: host,
        wedding: PlanEvent(
          id: 'wedding-1',
          type: PlanEventType.wedding,
          date: DateTime(2027, 3, 4),
        ),
      );
      expect(_key('guests-invite-card-ready'), findsNothing);
    });

    testWidgets('no «جاهزة» without the wedding\'s day', (tester) async {
      await _pump(
        tester,
        card: host,
        wedding: const PlanEvent(
          id: 'wedding-1',
          type: PlanEventType.wedding,
          mapUrl: 'https://maps.app.goo.gl/x',
        ),
      );
      expect(_key('guests-invite-card-ready'), findsNothing);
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
          of: _key('guest-row-facts-a'),
          matching: find.textContaining('الأصدقاء'),
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<Text>(_key('guest-row-phone-a')).data,
        _phone('0771234567'),
      );
      expect(
        find.descendant(
          of: _key('guest-row-facts-e'),
          matching: find.textContaining('بدون'),
        ),
        findsOneWidget,
      );
      expect(
        tester.widget<Text>(_key('guest-row-phone-e')).data,
        _phone('0700111222'),
      );
    });

    // The coordinator's review (2026-12-05): at 320·1.3 the number broke
    // across two lines, its groups swapped («567 +967 771 234»), and a «·»
    // was left at a line's end. A number is one left-to-right piece, never
    // split; when the group and the number do not fit one line the number
    // goes whole to the next, and no «·» is left at either end of a line.
    for (final (width, scale) in [..._sizes, (320.0, 1.0)]) {
      testWidgets('the number is one left-to-right line at $width·$scale', (
        tester,
      ) async {
        await _pump(tester, width: width, scale: scale);
        for (final id in ['a', 'b', 'c', 'd', 'e']) {
          final phone = _key('guest-row-phone-$id');
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(of: phone, matching: find.byType(RichText)),
          );
          expect(paragraph.textDirection, TextDirection.ltr, reason: id);
          expect(_linesOf(tester, phone), 1, reason: '$id at $width·$scale');
          final facts = tester.widget<Text>(_facts(id)).data!;
          final factsRect = _rect(tester, _facts(id));
          final phoneRect = _rect(tester, phone);
          final sameLine =
              (phoneRect.center.dy - factsRect.center.dy).abs() < 4;
          if (sameLine) {
            // One line: the dot is between the words and the number.
            expect(phoneRect.right, lessThanOrEqualTo(factsRect.left + 1));
            expect(_linesOf(tester, _facts(id)), 1, reason: id);
          } else {
            // Two lines: the number under the words, and no dot left.
            expect(phoneRect.top, greaterThanOrEqualTo(factsRect.bottom - 1));
            expect(facts.trim().endsWith('·'), isFalse, reason: id);
            expect(facts.trim().startsWith('·'), isFalse, reason: id);
          }
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the state beside the name on a wide row', (tester) async {
      // Changed on purpose (G8): the state's words and icon («أكّد الحضور»)
      // are wider than «أكّد», so at 400 they go under the line; a wider row
      // keeps them beside.
      await _pump(tester, width: 520, scale: 1);
      final name = _rect(tester, find.text('أحمد محمد الحيمي'));
      final state = _rect(
        tester,
        find.descendant(
          of: _key('guest-row-a'),
          matching: find.text('أكّد الحضور'),
        ),
      );
      expect(state.right, lessThan(name.left));
      expect(state.top, lessThan(name.bottom));
    });

    testWidgets('the state under the line on a narrow row', (tester) async {
      await _pump(tester, width: 360, scale: 1.3);
      final phone = _rect(tester, _key('guest-row-phone-a'));
      final state = _rect(
        tester,
        find.descendant(
          of: _key('guest-row-a'),
          matching: find.text('أكّد الحضور'),
        ),
      );
      expect(state.top, greaterThanOrEqualTo(phone.bottom));
      expect(tester.takeException(), isNull);
    });
  });

  // The coordinator's review (2026-12-05): G8 and the row of the approved
  // drawing: the state words and colours with their icons, two letters on a
  // neutral circle, and the chips with their counts and coloured dots.
  group('G8: the states, the letters and the chips', () {
    JourneyTag tagOf(WidgetTester tester, String id) => tester.widget(
      find.descendant(
        of: _key('guest-row-$id'),
        matching: find.byType(JourneyTag),
      ),
    );

    testWidgets('each state its word, colour and icon', (tester) async {
      await _pump(tester);
      final expected = {
        'a': (
          'أكّد الحضور',
          AarastV3Color.mint,
          AarastV3Color.mintSoft,
          LucideIcons.check,
        ),
        'b': (
          'لم يردّ بعد',
          AarastV3Color.amber,
          AarastV3Color.amberSoft,
          LucideIcons.hourglass,
        ),
        'e': (
          'بلا دعوة',
          AarastV3Color.danger,
          AarastV3Color.dangerSoft,
          LucideIcons.alertTriangle,
        ),
        // Not in the drawing: a decline is an answer, not a send due, so it
        // keeps the neutral tone the no-answer tag had.
        'd': (
          'اعتذر',
          AarastV3Color.textMuted,
          AarastV3Color.line,
          LucideIcons.x,
        ),
      };
      for (final MapEntry(key: id, value: (label, color, soft, icon))
          in expected.entries) {
        final tag = tagOf(tester, id);
        expect(tag.label, label, reason: id);
        expect(tag.color, color, reason: id);
        expect(tag.soft, soft, reason: id);
        expect(tag.icon, icon, reason: id);
      }
    });

    testWidgets("a bride's guests in the feminine", (tester) async {
      await _pump(tester, profile: JourneyProfile.bride);
      expect(tagOf(tester, 'a').label, 'أكّدت الحضور');
      expect(tagOf(tester, 'b').label, 'لم تردّ بعد');
      expect(tagOf(tester, 'd').label, 'اعتذرت');
      expect(
        find.descendant(
          of: _key('guest-filter-confirmed'),
          matching: find.text('أكدن الحضور (1)'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('two letters on a neutral circle', (tester) async {
      await _pump(tester);
      final avatar = tester.widget<JourneyAvatar>(
        find.descendant(
          of: _key('guest-row-a'),
          matching: find.byType(JourneyAvatar),
        ),
      );
      expect(avatar.letter, 'أ م');
      expect(avatar.color, AarastV3Color.line);
    });

    testWidgets('the chips: counts, order and dots', (tester) async {
      await _pump(tester);
      final chips = {
        'all': ('الكل (5)', null),
        'confirmed': ('أكدوا الحضور (1)', AarastV3Color.mint),
        'pending': ('لم يردّوا (2)', AarastV3Color.amber),
        'notTold': ('بلا دعوة (1)', AarastV3Color.danger),
        'declined': ('اعتذروا (1)', AarastV3Color.textMuted),
        'noPhone': ('بدون رقم (0)', null),
      };
      double? previous;
      for (final MapEntry(key: name, value: (label, dot)) in chips.entries) {
        final chip = _key('guest-filter-$name');
        final drawn = tester.widget<JourneyChip>(chip);
        expect(drawn.label, label, reason: name);
        expect(drawn.dot, dot, reason: name);
        // In reading order, right to left.
        final right = _rect(tester, chip).right;
        if (previous != null) expect(right, lessThan(previous), reason: name);
        previous = right;
      }

      await _tap(tester, 'guest-filter-notTold');
      expect(_key('guest-row-e'), findsOneWidget);
      expect(_key('guest-row-b'), findsNothing);
      await _tap(tester, 'guest-filter-all');
      await _tap(tester, 'guest-filter-pending');
      expect(_key('guest-row-b'), findsOneWidget);
      expect(_key('guest-row-c'), findsOneWidget);
      expect(_key('guest-row-e'), findsNothing);
    });
  });
}
