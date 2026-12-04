import 'package:aarast_mobile/core/media/media_upload_api.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/core/utils/app_clock.dart';
import 'package:aarast_mobile/features/chat/data/chat_api.dart';
import 'package:aarast_mobile/features/chat/data/chat_realtime_client.dart';
import 'package:aarast_mobile/features/chat/models/chat_models.dart';
import 'package:aarast_mobile/features/chat/providers/chat_provider.dart';
import 'package:aarast_mobile/features/marketplace/data/marketplace_api.dart';
import 'package:aarast_mobile/features/marketplace/models/marketplace_models.dart';
import 'package:aarast_mobile/features/provider_portal/providers/provider_dashboard_provider.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_offer_screen.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_portal_tabs.dart';
import 'package:aarast_mobile/features/provider_portal/screens/provider_request_screen.dart';
import 'package:aarast_mobile/features/provider_portal/widgets/provider_request_cards.dart';
import 'package:aarast_mobile/features/provider_portal/widgets/provider_request_parts.dart'
    show providerPersonColor;
import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart'
    show JourneyAvatar;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../support/app_route_table.dart';
import '../../support/facts.dart';

// Provider slice 2 (D37): the request from its arrival to the offer. p13
// home, p15 lists, p16 new request, p17 offer, p18 apology, p19 answered,
// p20 ended, p45 quick offer. Nothing shows a figure or a promise the server
// does not keep (reasons). Since B2 (D50) a request carries its seven-day
// answer window, an offer its version, and the customer's phone and budget
// reach the provider only when shared.

final _now = appNow();
final _today = DateTime(_now.year, _now.month, _now.day);
String _day(DateTime day) =>
    '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

Map<String, dynamic> quoteJson({
  String id = 'quote-1',
  String status = 'SENT',
  String name = 'محمد الحمدي',
  String eventDate = '2027-01-21',
  List<Map<String, dynamic>> offers = const [],
  Map<String, dynamic>? booking,
  DateTime? createdAt,
  bool share = false,
}) => {
  'id': id,
  'providerId': 'provider-1',
  'status': status,
  // B-04: seven days from the request to answer it.
  'expiresAt': (createdAt ?? _now.subtract(const Duration(days: 1)))
      .add(const Duration(days: 7))
      .toUtc()
      .toIso8601String(),
  // B-08: the server sends the phone and the budget only when shared.
  'shareBudget': share,
  'shareContact': share,
  'contactName': name,
  'contactPhone': share ? '777123456' : null,
  'budgetMin': share ? '300000' : null,
  'budgetMax': share ? '600000' : null,
  'guestCount': 124,
  'eventDate': eventDate,
  'message': 'نشتي تصوير الزفة من دخول العريس',
  'location': {'governorate': 'أمانة العاصمة', 'city': 'صنعاء'},
  'service': {
    'id': 'service-1',
    'providerId': 'provider-1',
    'title': 'صور وفيديو',
  },
  'weddingPlan': {'id': 'plan-1', 'title': 'عرس محمد', 'currency': 'YER'},
  'offers': offers,
  'booking': ?booking,
  'createdAt': (createdAt ?? _now.subtract(const Duration(days: 1)))
      .toUtc()
      .toIso8601String(),
  'updatedAt': _now.toUtc().toIso8601String(),
};

Map<String, dynamic> offerJson({
  String id = 'offer-1',
  String status = 'PENDING',
  DateTime? validUntil,
}) => {
  'id': id,
  'status': status,
  'title': 'صور وفيديو',
  'message': 'تصوير ليلة كاملة',
  'amount': '550000',
  'currency': 'YER',
  'validUntil': (validUntil ?? _now.add(const Duration(days: 8)))
      .toUtc()
      .toIso8601String(),
};

Map<String, dynamic> bookingJson({
  String id = 'booking-1',
  String quoteId = 'quote-1',
  String status = 'REQUESTED',
  String? day,
  String name = 'محمد الحمدي',
}) => {
  'id': id,
  'quoteRequestId': quoteId,
  'providerId': 'provider-1',
  'eventDate': day ?? '2027-01-21',
  'status': status,
  'lifecycleStatus': status,
  'customerName': name,
};

void main() {
  group('p13 home', () {
    testWidgets('who waits, since when, and «ردّ الحين» opens the requests', (
      tester,
    ) async {
      final opened = <int>[];
      final api = RequestsApi(
        quotes: [
          quoteJson(),
          quoteJson(id: 'quote-2', name: 'سلمى السقاف', status: 'VIEWED'),
          quoteJson(id: 'quote-3', name: 'عادل الريمي'),
        ],
      );
      await pumpHarness(tester, api, home: (tab) => opened.add(tab));

      expect(find.text('استوديو ضوء صنعاء'), findsOneWidget);
      expect(find.text(facts('تصوير · صنعاء')), findsOneWidget);
      // Changed on purpose (2026-11-17): no «ينتظرونك» above a headline
      // that says it. And (critique ب3) said for any provider.
      // Changed on purpose (Rashad 2026-11-17): the home's hero, the
      // count in its big figure beside its words.
      expect(
        find.descendant(
          of: find.byKey(const Key('provider-home-waiting')),
          matching: find.byKey(const ValueKey('provider-waiting-figure')),
        ),
        findsOneWidget,
      );
      expect(find.text('3'), findsOneWidget);
      expect(find.text('طلبات تنتظر ردك'), findsOneWidget);
      // B-04: the first of them to end, as p13 draws it.
      expect(
        find.text(facts('أقدمها من أمس · ينتهي بعد 6 أيام')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('provider-home-answer')));
      expect(opened, [1]);
    });

    testWidgets('an accepted offer asks to book, and this week lists the '
        'confirmed weddings', (tester) async {
      final inThree = _today.add(const Duration(days: 3));
      final api = RequestsApi(
        quotes: [
          quoteJson(status: 'ACCEPTED', booking: bookingJson()),
          quoteJson(
            id: 'quote-2',
            name: 'عادل الريمي',
            status: 'ACCEPTED',
            eventDate: _day(inThree),
          ),
        ],
        bookings: [
          bookingJson(),
          bookingJson(
            id: 'booking-2',
            quoteId: 'quote-2',
            status: 'CONFIRMED',
            day: _day(inThree),
            name: 'عادل الريمي',
          ),
        ],
      );
      await pumpHarness(tester, api, home: (_) {});

      expect(find.byKey(const Key('provider-home-none-waiting')), findsOne);
      // Critique ب4: the customer may be the bride.
      expect(find.text('محمد قبلوا عرضك'), findsOneWidget);
      // RA-MO-303 (2026-11-13): the customer may be a bride.
      expect(find.text('طلب حجز الخميس 21 يناير'), findsOneWidget);
      expect(find.text('عرس عادل الريمي · صور وفيديو'), findsOneWidget);

      await tester.tap(
        find.byKey(const Key('provider-home-confirm-booking-1')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ProviderRequestScreen), findsOneWidget);
      expect(
        find.byKey(const Key('provider-booking-confirm-booking-1')),
        findsOne,
      );
    });
  });

  group('p15 requests and p20 ended', () {
    List<Map<String, dynamic>> allStates() => [
      quoteJson(),
      quoteJson(id: 'quote-2', name: 'سلمى السقاف', status: 'VIEWED'),
      quoteJson(
        id: 'quote-3',
        name: 'فهد العمري',
        status: 'ACCEPTED',
        booking: bookingJson(id: 'booking-3', quoteId: 'quote-3'),
      ),
      quoteJson(
        id: 'quote-4',
        name: 'خالد',
        status: 'RESPONDED',
        offers: [offerJson()],
      ),
      quoteJson(
        id: 'quote-5',
        name: 'يحيى',
        status: 'ACCEPTED',
        booking: bookingJson(
          id: 'booking-5',
          quoteId: 'quote-5',
          status: 'CONFIRMED',
        ),
      ),
      quoteJson(id: 'quote-6', name: 'خالد المطري', status: 'CANCELLED'),
      quoteJson(
        id: 'quote-7',
        name: 'عادل',
        status: 'RESPONDED',
        offers: [offerJson(validUntil: _now.subtract(const Duration(days: 1)))],
      ),
      quoteJson(
        id: 'quote-8',
        name: 'فهد',
        status: 'REJECTED',
        offers: [offerJson(status: 'REJECTED')],
      ),
    ];

    testWidgets('requests not read are not said to be none', (tester) async {
      // «ما وصلك طلب لسا» on a list that failed to load was untrue; the
      // hero under it was already held back, the header line was not.
      await pumpHarness(tester, _UnreadRequestsApi());
      expect(find.text('لم يصلك طلب بعد'), findsNothing);
      expect(find.text('لم نتمكن من قراءة الطلبات'), findsOneWidget);
      expect(find.byKey(const Key('provider-requests-hero')), findsNothing);
    });

    testWidgets('the lists are read from the request, offer and booking', (
      tester,
    ) async {
      await pumpHarness(tester, RequestsApi(quotes: allStates()));

      // Changed on purpose (Rashad 2026-11-17): the hero says who waits,
      // and the header line names the whole.
      expect(find.text('طلبان ينتظران ردك'), findsOneWidget);
      expect(find.text('8 طلبات'), findsOneWidget);
      // Not the chips' counts again: since when the oldest waits.
      expect(find.textContaining('أقدمها من'), findsOneWidget);
      expect(
        find.byKey(const Key('provider-requests-hero-ends')),
        findsOneWidget,
      );
      // The hero says how many wait; the «جديد» chip does not say it again
      // (the same «2» was said three times, v10).
      expect(find.text('جديد 2'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('provider-requests-tab-fresh')),
          matching: find.text('جديد'),
        ),
        findsOneWidget,
      );
      expect(find.text('رددت 1'), findsOneWidget);
      expect(find.text('محجوز 1'), findsOneWidget);
      expect(find.text('انتهى'), findsOneWidget);
      expect(find.text('محمد الحمدي'), findsOneWidget);
      // The card's line: the day, the city, and the budget when shared.
      expect(find.text(facts('الخميس 21 يناير · صنعاء')), findsWidgets);
      expect(find.text('أكّد الحجز: طلب حجز'), findsOneWidget);
      expect(find.text('قبلوا عرضك'), findsOneWidget);
      // B-04: each new request counts its seven days, as p15 draws it.
      expect(find.text('ردّ: بقي 6 أيام'), findsNWidgets(2));
      // When it arrived, said as such: not a bare date beside the wedding's.
      expect(find.text('وصل أمس'), findsWidgets);

      await tester.tap(find.byKey(const Key('provider-requests-tab-replied')));
      await tester.pumpAndSettle();
      expect(find.text('خالد'), findsOneWidget);
      expect(find.textContaining('عرضك صالح حتى'), findsOneWidget);

      await tester.tap(find.byKey(const Key('provider-requests-tab-ended')));
      await tester.pumpAndSettle();
      expect(find.text('ما لم يكتمل، ولماذا'), findsOneWidget);
      expect(find.text('انتهى عرضك لعادل'), findsOneWidget);
      // Critique ب4: the customer may be the bride.
      expect(find.text('فهد اختاروا غيرك'), findsOneWidget);
      expect(find.text('خالد المطري ألغوا الطلب'), findsOneWidget);
      expect(find.text('قبل أن ترد. لا شيء عليك.'), findsOneWidget);
      expect(find.textContaining('السبب'), findsNothing);
      expect(find.textContaining('بلا رد'), findsNothing);

      await tester.tap(find.byKey(const Key('provider-offer-renew-quote-7')));
      await tester.pumpAndSettle();
      expect(find.byType(ProviderOfferScreen), findsOneWidget);
      expect(
        find.byKey(const Key('provider-offer-validity-keep')),
        findsNothing,
      );
    });

    testWidgets('a card opens its request', (tester) async {
      await pumpHarness(tester, RequestsApi(quotes: [quoteJson()]));
      await tester.tap(find.byKey(const Key('provider-request-quote-1')));
      await tester.pumpAndSettle();
      expect(find.text('طلب جديد'), findsOneWidget);
    });

    // RA-MO-290: the request showed what the phone held when the list was
    // read; a change since (the customer's booking request) never showed.
    testWidgets('a request is read again when opened, and when pulled', (
      tester,
    ) async {
      final api = RequestsApi(quotes: [quoteJson()]);
      await pumpHarness(tester, api);
      api._quotes.single['message'] = 'غيرنا الوقت للعصر';

      await tester.tap(find.byKey(const Key('provider-request-quote-1')));
      await tester.pumpAndSettle();
      expect(find.text('«غيرنا الوقت للعصر»'), findsOneWidget);

      api._quotes.single['message'] = 'والعدد صار 150';
      await tester.fling(find.text('طلب جديد'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(find.text('«والعدد صار 150»'), findsOneWidget);
    });
  });

  group('p16 new request and p18 apology', () {
    testWidgets('shows what the server holds, never his phone or budget', (
      tester,
    ) async {
      final api = RequestsApi(quotes: [quoteJson()]);
      await pumpHarness(tester, api, initial: '/provider/requests/quote-1');

      expect(find.text('طلب جديد'), findsOneWidget);
      expect(find.textContaining('وصل أمس'), findsOneWidget);
      expect(find.text('محمد الحمدي'), findsOneWidget);
      expect(find.textContaining('الخميس 21 يناير'), findsOneWidget);
      // RA-MO-335: the capital and its city are one place, said once.
      expect(find.text('صنعاء'), findsOneWidget);
      expect(find.textContaining('أمانة العاصمة'), findsNothing);
      expect(find.text('124 تقريبًا'), findsOneWidget);
      expect(find.text('صور وفيديو'), findsOneWidget);
      expect(find.text('«نشتي تصوير الزفة من دخول العريس»'), findsOneWidget);
      expect(find.text('يوم الخميس متاح عندك'), findsOneWidget);
      expect(find.textContaining('777123456'), findsNothing);
      expect(find.textContaining('300'), findsNothing);
      expect(find.text('المناسبة'), findsNothing);
      expect(find.text('الفترة'), findsNothing);
      expect(api.statusUpdates, ['quote-1:VIEWED']);

      await tester.tap(find.byKey(const Key('provider-request-ask')));
      await tester.pumpAndSettle();
      expect(find.text('محادثة الطلب quote-1'), findsOneWidget);
    });

    testWidgets('a confirmed booking on that day is said, at day level', (
      tester,
    ) async {
      final api = RequestsApi(
        quotes: [quoteJson()],
        bookings: [
          bookingJson(id: 'booking-9', quoteId: 'quote-9', status: 'CONFIRMED'),
        ],
      );
      await pumpHarness(tester, api, initial: '/provider/requests/quote-1');
      expect(find.text('يوم الخميس عندك حجز مؤكد'), findsOneWidget);
    });

    testWidgets('the apology goes to the chat, declines, and closes the day', (
      tester,
    ) async {
      final api = RequestsApi(quotes: [quoteJson()]);
      final chat = await pumpHarness(tester, api);
      await tester.tap(find.byKey(const Key('provider-request-quote-1')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('provider-quote-decline-quote-1')));
      await tester.pumpAndSettle();
      expect(find.text('اعتذار من محمد؟'), findsOneWidget);
      expect(find.text('ونغلق ليلة الخميس في تقويمك'), findsOneWidget);

      // Nothing is sent before a reason is picked.
      await tester.tap(find.byKey(const Key('provider-quote-decline-confirm')));
      await tester.pumpAndSettle();
      expect(chat.sent, isEmpty);

      await tester.tap(find.byKey(const Key('provider-decline-busy')));
      await tester.pumpAndSettle();
      expect(
        find.text('«نعتذر، لا نستطيع ليلة 21 يناير. أتمّ الله لكم على خير.»'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('provider-quote-decline-confirm')));
      await tester.pumpAndSettle();

      expect(chat.sent, [
        'quote-1:نعتذر، لا نستطيع ليلة 21 يناير. أتمّ الله لكم على خير.',
      ]);
      expect(api.statusUpdates, ['quote-1:VIEWED', 'quote-1:REJECTED']);
      expect(api.blocked, [DateTime(2027, 1, 21)]);
      expect(find.byType(ProviderRequestScreen), findsNothing);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('another reason sends its line and closes no day', (
      tester,
    ) async {
      final api = RequestsApi(quotes: [quoteJson()]);
      final chat = await pumpHarness(
        tester,
        api,
        initial: '/provider/requests/quote-1',
      );
      await tester.tap(find.byKey(const Key('provider-quote-decline-quote-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('provider-decline-area')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('provider-quote-decline-confirm')));
      await tester.pumpAndSettle();

      expect(chat.sent.single, contains('خارج منطقة عملنا'));
      expect(api.blocked, isEmpty);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('a failed line declines nothing', (tester) async {
      final api = RequestsApi(quotes: [quoteJson()]);
      final chat = await pumpHarness(
        tester,
        api,
        initial: '/provider/requests/quote-1',
      );
      chat.failSend = true;
      await tester.tap(find.byKey(const Key('provider-quote-decline-quote-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('provider-decline-other')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('provider-quote-decline-confirm')));
      await tester.pumpAndSettle();

      expect(api.statusUpdates, ['quote-1:VIEWED']);
      expect(find.text('ما وصلت الرسالة'), findsOneWidget);
    });
  });

  group('p17 offer', () {
    testWidgets('a package fills the title and price; the preview sends it', (
      tester,
    ) async {
      final api = RequestsApi(quotes: [quoteJson()], packages: packages);
      await pumpHarness(
        tester,
        api,
        initial: '/provider/requests/quote-1/offer',
      );

      expect(find.text('عرضك لمحمد'), findsOneWidget);
      expect(find.text('ر.ي'), findsOneWidget);
      expect(find.text('الدفعة المقدمة'), findsNothing);
      expect(find.text('الباقي'), findsNothing);
      expect(find.text('مخصص'), findsOneWidget);
      // A package in another currency cannot price this plan's offer.
      expect(find.text('باقة بالريال السعودي'), findsNothing);

      // The request's facts in one line above the form.
      expect(
        find.text(facts('الخميس 21 يناير · صنعاء · 124 ضيفًا')),
        findsOneWidget,
      );
      // Why the currency does not change.
      expect(find.text('السعر بعملة خطة العرس: ريال يمني.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('provider-offer-package-pkg-2')));
      await tester.pumpAndSettle();
      expect(find.text('550,000'), findsOneWidget);
      // The package fills what it includes too, as the quick offer does.
      expect(find.text('تصوير ليلة كاملة بالفيديو'), findsOneWidget);
      await tester.tap(find.byKey(const Key('provider-offer-package-pkg-1')));
      await tester.pumpAndSettle();
      expect(find.text('تصوير الليلة'), findsOneWidget);
      await tester.tap(find.byKey(const Key('provider-offer-package-pkg-2')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('provider-offer-message')),
        '300 صورة معدّلة وفيلم 10 دقايق. الدرون مش داخل.',
      );
      await tester.tap(find.byKey(const Key('provider-offer-preview')));
      await tester.pumpAndSettle();
      expect(find.text('هكذا يصل إلى محمد'), findsOneWidget);
      expect(find.text('550,000\u00a0ر.ي'), findsOneWidget);

      final before = appNow();
      await tester.tap(find.byKey(const Key('provider-offer-submit')));
      await tester.pumpAndSettle();
      final created = api.created.single;
      expect(created.title, 'صور وفيديو');
      expect(created.amount, '550000');
      expect(created.currency, 'YER');
      expect(
        created.validUntil!
            .difference(before.add(const Duration(days: 10)))
            .inMinutes
            .abs(),
        lessThan(2),
      );
      expect(find.byType(ProviderOfferScreen), findsNothing);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('his own words stay when a package is picked, and a line '
        'typed but not added goes with the offer', (tester) async {
      final api = RequestsApi(quotes: [quoteJson()], packages: packages);
      await pumpHarness(
        tester,
        api,
        initial: '/provider/requests/quote-1/offer',
      );
      await tester.enterText(
        find.byKey(const Key('provider-offer-message')),
        'كلامي أنا',
      );
      await tester.tap(find.byKey(const Key('provider-offer-package-pkg-2')));
      await tester.pumpAndSettle();
      expect(find.text('كلامي أنا'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('provider-offer-line-label')),
        'ألبوم 40 صورة',
      );
      await tester.ensureVisible(
        find.byKey(const Key('provider-offer-preview')),
      );
      await tester.tap(find.byKey(const Key('provider-offer-preview')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('provider-offer-preview-line-ألبوم 40 صورة')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('provider-offer-submit')));
      await tester.pumpAndSettle();
      final lines = api.created.single.lines!;
      expect(lines.single.label, 'ألبوم 40 صورة');
      expect(lines.single.kind, 'INCLUDED');
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('a hidden extra price does not block the offer preview', (
      tester,
    ) async {
      final api = RequestsApi(quotes: [quoteJson()], packages: packages);
      await pumpHarness(
        tester,
        api,
        initial: '/provider/requests/quote-1/offer',
      );
      await tester.tap(find.byKey(const Key('provider-offer-package-pkg-2')));
      await tester.enterText(
        find.byKey(const Key('provider-offer-message')),
        'الخدمة المتفق عليها',
      );
      final extra = find.byKey(const Key('provider-offer-line-kind-EXTRA'));
      await tester.ensureVisible(extra);
      await tester.tap(extra);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('provider-offer-line-amount')),
        '50000',
      );
      final included = find.byKey(
        const Key('provider-offer-line-kind-INCLUDED'),
      );
      await tester.ensureVisible(included);
      await tester.tap(included);
      await tester.pumpAndSettle();
      final preview = find.byKey(const Key('provider-offer-preview'));
      await tester.ensureVisible(preview);
      await tester.tap(preview);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('provider-offer-submit')), findsOneWidget);
      expect(find.text('50000'), findsNothing);
      expect(api.created, isEmpty);
    });

    testWidgets('an empty price or message is named, nothing is sent', (
      tester,
    ) async {
      final api = RequestsApi(quotes: [quoteJson()]);
      await pumpHarness(
        tester,
        api,
        initial: '/provider/requests/quote-1/offer',
      );
      await tester.tap(find.byKey(const Key('provider-offer-preview')));
      await tester.pumpAndSettle();
      expect(find.text('اكتب سعر العرض.'), findsOneWidget);
      expect(find.text('اكتب ما يشمله العرض.'), findsOneWidget);
      expect(find.text('هكذا يصل إلى محمد'), findsNothing);
      expect(api.created, isEmpty);
    });
  });

  group('p19 answered', () {
    testWidgets('the offer, its version, its end date, the edit and the '
        'withdrawal; no seen line', (tester) async {
      final api = RequestsApi(
        quotes: [
          quoteJson(status: 'RESPONDED', offers: [offerJson()]),
        ],
      );
      await pumpHarness(tester, api, initial: '/provider/requests/quote-1');

      expect(find.text('محمد الحمدي'), findsOneWidget);
      expect(find.text(facts('الخميس 21 يناير · صور وفيديو')), findsOneWidget);
      expect(find.text('رددت'), findsOneWidget);
      // B-06: p19 «550,000 ر.ي · نسخة 1».
      expect(find.text('550,000\u00a0ر.ي · نسخة 1'), findsOneWidget);
      expect(find.textContaining('صالح حتى'), findsOneWidget);
      expect(find.textContaining('بقي 8 أيام'), findsOneWidget);
      expect(find.text('تعديل العرض'), findsOneWidget);
      expect(find.text('سحب العرض'), findsOneWidget);
      expect(
        find.text(
          'التعديل يصلهم نسخة 2 تبيّن ما تغيّر. والسحب يغلق العرض ويبلغهم بسطر هادئ.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('شافه'), findsNothing);
      expect(
        find.byKey(const Key('provider-quote-decline-quote-1')),
        findsNothing,
      );
      expect(api.statusUpdates, isEmpty);
    });

    testWidgets('«اسحب العرض» asks first, then the request is new again with '
        'seven days (B-03)', (tester) async {
      final api = RequestsApi(
        quotes: [
          quoteJson(status: 'RESPONDED', offers: [offerJson()]),
        ],
      );
      await pumpHarness(tester, api, initial: '/provider/requests/quote-1');

      await tester.tap(
        find.byKey(const Key('provider-offer-withdraw-quote-1')),
      );
      await tester.pumpAndSettle();
      expect(find.text('سحب عرضك لمحمد؟'), findsOneWidget);
      await tester.tap(find.byKey(const Key('provider-offer-withdraw-keep')));
      await tester.pumpAndSettle();
      expect(api.withdrawn, isEmpty);

      await tester.tap(
        find.byKey(const Key('provider-offer-withdraw-quote-1')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('provider-offer-withdraw-confirm')),
      );
      await tester.pumpAndSettle();
      expect(api.withdrawn, ['offer-1']);
      // The request is p16 again, with what happened and his new deadline.
      expect(find.text('طلب جديد'), findsOneWidget);
      expect(
        find.byKey(const Key('provider-request-withdrawn')),
        findsOneWidget,
      );
      expect(find.textContaining('سُحب عرضك اليوم.'), findsOneWidget);
    });
  });

  group('B-04 and B-08 on p15, p16 and p20', () {
    testWidgets('a new request counts its days left, and an unanswered one '
        'ends in «انتهى»', (tester) async {
      final api = RequestsApi(
        quotes: [
          quoteJson(),
          quoteJson(id: 'quote-2', name: 'يحيى السنيدار', status: 'EXPIRED'),
        ],
      );
      await pumpHarness(tester, api);

      expect(find.text('ردّ: بقي 6 أيام'), findsOneWidget);
      await tester.tap(find.text('انتهى').first);
      await tester.pumpAndSettle();
      expect(find.text('انتهى طلب يحيى السنيدار بلا رد'), findsOneWidget);
      expect(
        find.text('7 أيام بلا رد منك، وهذا يُحسب في سرعة ردك.'),
        findsOneWidget,
      );
    });

    testWidgets('p16 says what was not shared, and shows what was', (
      tester,
    ) async {
      final api = RequestsApi(
        quotes: [
          quoteJson(),
          quoteJson(id: 'quote-2', name: 'عادل الريمي', share: true),
        ],
      );
      await pumpHarness(tester, api, initial: '/provider/requests/quote-1');
      expect(
        // The customer may be the bride: «them», as the apology says.
        find.text(
          'ميزانيتهم ورقمهم لا يصلانك إلا إذا شاركوهما. تحدّث معهم من «اسأل».',
        ),
        findsOneWidget,
      );
      expect(find.text('الميزانية'), findsNothing);

      final shared = RequestsApi(
        quotes: [quoteJson(id: 'quote-2', name: 'عادل الريمي', share: true)],
      );
      await pumpHarness(tester, shared, initial: '/provider/requests/quote-2');
      expect(
        find.text('300,000\u00a0إلى\u00a0600,000\u00a0ر.ي'),
        findsOneWidget,
      );
      expect(find.text('777123456'), findsOneWidget);
      expect(find.text('الميزانية'), findsOneWidget);
      expect(find.byKey(const Key('provider-request-privacy')), findsNothing);
    });
  });

  group('p45 quick offer', () {
    testWidgets('a package answers a new request in one tap', (tester) async {
      final api = RequestsApi(quotes: [quoteJson()], packages: packages);
      await pumpHarness(tester, api);

      // B-04: the quick line keeps the days left of the request.
      expect(find.text('ردّ سريع: بقي 6 أيام'), findsOneWidget);
      await tester.tap(find.byKey(const Key('provider-quick-offer-quote-1')));
      await tester.pumpAndSettle();
      expect(find.text('رد سريع'), findsOneWidget);
      // The request in sight before its price: its facts and its words.
      expect(
        find.text(facts('محمد الحمدي · الخميس 21 يناير · صنعاء · 124 ضيفًا')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('provider-quick-offer-request-message')),
          matching: find.text('«نشتي تصوير الزفة من دخول العريس»'),
        ),
        findsOneWidget,
      );
      expect(find.text('صور فقط · 350,000'), findsOneWidget);
      expect(find.text('صور وفيديو · 550,000'), findsOneWidget);
      expect(find.textContaining('آخر 5'), findsNothing);
      expect(find.textContaining('سعر الموسم'), findsNothing);
      expect(api.statusUpdates, ['quote-1:VIEWED']);

      await tester.tap(
        find.byKey(const Key('provider-quick-offer-package-pkg-2')),
      );
      await tester.pumpAndSettle();
      final before = appNow();
      await tester.tap(find.byKey(const Key('provider-quick-offer-send')));
      await tester.pumpAndSettle();

      final created = api.created.single;
      expect(created.title, 'صور وفيديو');
      expect(created.amount, '550000');
      expect(created.message, 'تصوير ليلة كاملة بالفيديو');
      expect(
        created.validUntil!
            .difference(before.add(const Duration(days: 10)))
            .inMinutes
            .abs(),
        lessThan(2),
      );
      await tester.pump(const Duration(seconds: 5));
    });

    // RA-BE-150 (Q-36): the quick line was offered whatever the day; for a
    // day he closed the server refuses the offer, so the card does not offer it.
    testWidgets('a day he closed offers no quick reply', (tester) async {
      final api = RequestsApi(quotes: [quoteJson()], packages: packages)
        ..blocked.add(DateTime(2027, 1, 21));
      await pumpHarness(tester, api);

      expect(find.text('ردّ: بقي 6 أيام'), findsOneWidget);
      expect(
        find.byKey(const Key('provider-quick-offer-quote-1')),
        findsNothing,
      );
    });

    testWidgets('a customer keeps one avatar colour whatever the row', (
      tester,
    ) async {
      Color avatarOf(String name) => tester
          .widget<JourneyAvatar>(
            find.descendant(
              of: find.ancestor(
                of: find.text(name),
                matching: find.byType(ProviderRequestCard),
              ),
              matching: find.byType(JourneyAvatar),
            ),
          )
          .color;
      await pumpHarness(
        tester,
        RequestsApi(
          quotes: [
            quoteJson(),
            quoteJson(id: 'quote-2', name: 'سلمى السقاف'),
          ],
        ),
      );
      final first = avatarOf('محمد الحمدي');
      await pumpHarness(
        tester,
        RequestsApi(
          quotes: [
            quoteJson(id: 'quote-2', name: 'سلمى السقاف'),
            quoteJson(id: 'quote-3', name: 'عادل الريمي'),
            quoteJson(createdAt: _now.subtract(const Duration(days: 2))),
          ],
        ),
      );
      expect(avatarOf('محمد الحمدي'), first);
      expect(first, providerPersonColor('محمد الحمدي'));
    });

    testWidgets('without a package the card simply opens the request', (
      tester,
    ) async {
      await pumpHarness(tester, RequestsApi(quotes: [quoteJson()]));
      expect(find.text('ردّ: بقي 6 أيام'), findsOneWidget);
      expect(
        find.byKey(const Key('provider-quick-offer-quote-1')),
        findsNothing,
      );
    });
  });
}

const packages = [
  ProviderPackage(
    id: 'pkg-1',
    providerId: 'provider-1',
    title: 'صور فقط',
    isActive: true,
    price: '350000',
    currency: 'YER',
    description: 'تصوير الليلة',
  ),
  ProviderPackage(
    id: 'pkg-2',
    providerId: 'provider-1',
    title: 'صور وفيديو',
    isActive: true,
    price: '550000',
    currency: 'YER',
    description: 'تصوير ليلة كاملة بالفيديو',
  ),
  ProviderPackage(
    id: 'pkg-3',
    providerId: 'provider-1',
    title: 'باقة بالريال السعودي',
    isActive: true,
    price: '5000',
    currency: 'SAR',
  ),
];

typedef CreatedOffer = ({
  String? title,
  String message,
  String amount,
  String currency,
  DateTime? validUntil,
  List<QuoteOfferLine>? lines,
});

/// Pumps the provider's request screens behind a router: `/` holds the
/// requests tab, `/home` the home tab (when [home] is given).
class _UnreadRequestsApi extends RequestsApi {
  @override
  Future<List<QuoteRequest>> getQuoteRequests() async =>
      throw const ApiException('ما فيه نت', isNetworkFailure: true);
}

Future<RecordingChatProvider> pumpHarness(
  WidgetTester tester,
  RequestsApi api, {
  String initial = '/',
  ValueChanged<int>? home,
  Size size = const Size(420, 1400),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final storage = AuthStorage(await SharedPreferences.getInstance());
  final chat = RecordingChatProvider(storage);
  addTearDown(chat.dispose);
  final dashboard = ProviderDashboardProvider(api);
  await dashboard.loadDashboard();
  final router = GoRouter(
    initialLocation: home == null ? initial : '/home',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: ProviderRequestsTab(),
          ),
        ),
      ),
      GoRoute(
        path: appRoute('/home'),
        builder: (_, _) => Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: ProviderHomeTab(onOpenTab: home ?? (_) {}),
          ),
        ),
      ),
      GoRoute(
        path: appRoute('/provider/requests/:id'),
        builder: (_, state) =>
            ProviderRequestScreen(quoteId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: appRoute('/provider/requests/:id/offer'),
        builder: (_, state) =>
            ProviderOfferScreen(quoteId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: appRoute('/quotes/:id/conversation'),
        builder: (_, state) => Scaffold(
          appBar: AppBar(),
          body: Text('محادثة الطلب ${state.pathParameters['id']}'),
        ),
      ),
      GoRoute(
        path: appRoute('/notifications'),
        builder: (_, _) => const Scaffold(body: Text('التنبيهات')),
      ),
      GoRoute(
        path: appRoute('/provider/notifications'),
        builder: (_, _) => const Scaffold(body: Text('تنبيهات المزود')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ProviderDashboardProvider>.value(
          value: dashboard,
        ),
        ChangeNotifierProvider<ChatProvider>.value(value: chat),
      ],
      child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return chat;
}

/// Records the lines sent to a request's chat.
class RecordingChatProvider extends ChatProvider {
  RecordingChatProvider(AuthStorage storage)
    : super(
        api: ChatApi(ApiClient(tokenProvider: () async => null)),
        realtime: ChatRealtimeClient(storage),
        authStorage: storage,
      );

  final sent = <String>[];
  bool failSend = false;

  @override
  List<ChatConversation> get conversations => const [];

  @override
  String? get errorMessage => failSend ? 'ما وصلت الرسالة' : null;

  @override
  Future<void> initialize() async {}

  @override
  Future<ChatConversation?> openQuote(String quoteRequestId) async =>
      ChatConversation.fromJson({
        'id': 'chat-$quoteRequestId',
        'canSend': true,
      });

  @override
  Future<bool> send(
    String conversationId,
    String body, {
    List<MediaUploadTicket> attachments = const [],
  }) async {
    if (failSend) return false;
    sent.add('${conversationId.replaceFirst('chat-', '')}:$body');
    return true;
  }
}

class RequestsApi extends ProviderDashboardApi {
  RequestsApi({
    List<Map<String, dynamic>> quotes = const [],
    this.bookings = const [],
    this.packages = const [],
  }) : _quotes = [for (final quote in quotes) Map.of(quote)],
       super(ApiClient(tokenProvider: () async => null));

  final List<Map<String, dynamic>> _quotes;
  final List<Map<String, dynamic>> bookings;
  final List<ProviderPackage> packages;
  final statusUpdates = <String>[];
  final created = <CreatedOffer>[];
  final blocked = <DateTime>[];
  final withdrawn = <String>[];

  /// B-03 as the server does it: the offer is taken back and the request
  /// waits for the provider again, seven days from now.
  @override
  Future<QuoteRequest> withdrawQuoteOffer({
    required String quoteOfferId,
    String? reason,
  }) async {
    withdrawn.add(quoteOfferId);
    final quote = _quotes.firstWhere(
      (item) => (item['offers'] as List).any(
        (offer) => (offer as Map)['id'] == quoteOfferId,
      ),
    );
    final now = appNow();
    quote['status'] = 'VIEWED';
    quote['expiresAt'] = now
        .add(const Duration(days: 7))
        .toUtc()
        .toIso8601String();
    quote['offers'] = [
      for (final offer in quote['offers'] as List)
        (offer as Map)['id'] == quoteOfferId
            ? {
                ...Map<String, dynamic>.from(offer),
                'status': 'WITHDRAWN',
                'withdrawnAt': now.toUtc().toIso8601String(),
              }
            : offer,
    ];
    return QuoteRequest.fromJson(quote);
  }

  @override
  Future<ProviderDashboardProfile> getProfile() async =>
      const ProviderDashboardProfile(
        id: 'provider-1',
        businessName: 'استوديو ضوء صنعاء',
        status: 'ACTIVE',
        ratingAverage: 0,
        ratingCount: 0,
        city: MarketplaceCity(id: 'city-1', nameAr: 'صنعاء'),
        primaryCategory: ProviderCategory(id: 'cat-1', nameAr: 'تصوير'),
      );

  @override
  Future<ProviderDashboardSummary> getSummary() async =>
      ProviderDashboardSummary.empty();

  @override
  Future<List<MarketplaceService>> getServices() async => const [];

  @override
  Future<List<ProviderPackage>> getPackages() async => packages;

  @override
  Future<List<QuoteRequest>> getQuoteRequests() async => [
    for (final quote in _quotes) QuoteRequest.fromJson(quote),
  ];

  @override
  Future<List<ProviderReview>> getReviews() async => const [];

  @override
  Future<List<MarketplaceBooking>> getBookings() async => [
    for (final booking in bookings) MarketplaceBooking.fromJson(booking),
  ];

  @override
  Future<List<DateTime>> getBlockedDates() async => blocked;

  @override
  Future<void> blockDate(DateTime day) async =>
      blocked.add(DateTime(day.year, day.month, day.day));

  @override
  Future<QuoteRequest> updateQuoteRequestStatus({
    required String quoteRequestId,
    required String status,
    String? declineReason,
    String? declineMessage,
    bool blockDay = false,
  }) async {
    statusUpdates.add('$quoteRequestId:$status');
    final quote = _quotes.firstWhere((item) => item['id'] == quoteRequestId);
    quote['status'] = status;
    if (blockDay) {
      final day = DateTime.parse(quote['eventDate'].toString());
      blocked.add(DateTime(day.year, day.month, day.day));
    }
    return QuoteRequest.fromJson(quote);
  }

  @override
  Future<QuoteOffer> createQuoteOffer({
    required String quoteRequestId,
    required String message,
    required String amount,
    required String currency,
    String? title,
    DateTime? validUntil,
    List<QuoteOfferLine>? lines,
    int? deliveryDays,
  }) async {
    created.add((
      title: title,
      message: message,
      amount: amount,
      currency: currency,
      validUntil: validUntil,
      lines: lines,
    ));
    final quote = _quotes.firstWhere((item) => item['id'] == quoteRequestId);
    quote['status'] = 'RESPONDED';
    quote['offers'] = [
      {
        'id': 'offer-new',
        'status': 'PENDING',
        'title': title,
        'message': message,
        'amount': amount,
        'currency': currency,
        'validUntil': validUntil?.toUtc().toIso8601String(),
      },
    ];
    return QuoteOffer.fromJson({'id': 'offer-new', 'status': 'PENDING'});
  }
}
