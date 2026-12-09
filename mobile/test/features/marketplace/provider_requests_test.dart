import 'dart:async';

import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart'
    show JourneyProfile, JourneyProfileScope;
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/utils/app_clock.dart';
import 'package:aarast_mobile/features/chat/data/chat_api.dart';
import 'package:aarast_mobile/features/chat/models/chat_models.dart';
import 'package:aarast_mobile/features/finance/data/finance_api.dart';
import 'package:aarast_mobile/features/finance/models/money_summary.dart';
import 'package:aarast_mobile/features/finance/models/wedding_cost.dart';
import 'package:aarast_mobile/features/finance/providers/finance_provider.dart';
import 'package:aarast_mobile/features/marketplace/data/marketplace_api.dart';
import 'package:aarast_mobile/features/marketplace/models/marketplace_models.dart';
import 'package:aarast_mobile/features/marketplace/models/provider_board.dart';
import 'package:aarast_mobile/features/marketplace/providers/marketplace_provider.dart';
import 'package:aarast_mobile/features/marketplace/screens/provider_requests_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../support/app_text_scale.dart';
import '../../support/facts.dart';

// f01 the board, f04 offers side by side, f05 asking for the booking, x10
// declining politely, w31 an expired offer, x11 cancelling, and the review
// once the day passed.

const _photo = MarketplaceService(
  id: 'service-photo',
  providerId: 'p1',
  title: 'صور وفيديو',
  category: ProviderCategory(id: 'cat-photo', nameAr: 'تصوير'),
  isActive: true,
);

QuoteRequest _offer(
  String id,
  String provider,
  String? amount, {
  String lifecycle = 'RECEIVED',
  String offerStatus = 'PENDING',
  bool expired = false,
  MarketplaceBooking? booking,
  String? costId,
  String plan = 'plan-1',
}) => QuoteRequest(
  id: id,
  providerId: 'provider-$id',
  weddingPlanId: plan,
  status: lifecycle,
  lifecycleStatus: lifecycle,
  eventDate: DateTime(2027, 1, 21),
  provider: ProviderSummary(
    id: 'provider-$id',
    businessName: provider,
    ratingAverage: 4.8,
    ratingCount: 63,
  ),
  service: _photo,
  offers: [
    QuoteOffer(
      id: 'offer-$id',
      status: offerStatus,
      amount: amount,
      currency: 'YER',
      title: 'مصورين اثنين وألبوم',
      message: 'فيلم 10 دقائق',
      serverIsExpired: expired,
    ),
  ],
  booking: booking,
  costSuggestion: costId == null
      ? null
      : QuoteCostSuggestion(
          providerId: 'provider-$id',
          providerName: provider,
          suggestedAction: 'VIEW_COST',
          automaticCostCreated: true,
          costId: costId,
          availableActions: const ['VIEW_COST'],
        ),
);

QuoteRequest _waiting(String id, String provider) => QuoteRequest(
  id: id,
  providerId: 'provider-$id',
  weddingPlanId: 'plan-1',
  status: 'SENT',
  lifecycleStatus: 'PENDING_PROVIDER',
  provider: ProviderSummary(
    id: 'provider-$id',
    businessName: provider,
    ratingAverage: 0,
    ratingCount: 0,
  ),
  service: _photo,
);

MarketplaceBooking _booking(
  String status, {
  String? lifecycle,
  String? notHappenedReason,
}) => MarketplaceBooking.fromJson({
  'id': 'booking-1',
  'quoteRequestId': 'q1',
  'providerId': 'provider-q1',
  'eventDate': '2027-01-21',
  'status': status,
  'lifecycleStatus': lifecycle ?? status,
  'notHappenedReason': ?notHappenedReason,
});

QuoteRequest _accepted({MarketplaceBooking? booking}) => _offer(
  'q1',
  'ضوء صنعاء',
  '550000',
  lifecycle: 'ACCEPTED',
  offerStatus: 'ACCEPTED',
  booking: booking,
  costId: 'cost-q1',
);

void main() {
  group('f01 board', () {
    // G40: each item's directory categories as the money summary lists
    // them; المهر has none.
    const items = [
      (id: 'hall', name: 'القاعة', providerCategoryIds: ['cat-hall']),
      (id: 'photo', name: 'التصوير', providerCategoryIds: ['cat-photo']),
      (id: 'qat', name: 'القات', providerCategoryIds: ['cat-qat']),
      (id: 'mahr', name: 'المهر', providerCategoryIds: <String>[]),
    ];

    test(
      'G40: an item is a service by its server categories, not its name',
      () {
        final rows = buildProviderBoard(
          items: const [
            (
              id: 'incense',
              name: 'البخور',
              providerCategoryIds: ['cat-perfume'],
            ),
            (
              id: 'naqsh',
              name: 'المزينة والنقاشة',
              providerCategoryIds: ['cat-henna'],
            ),
            (id: 'subhia', name: 'الصبحية', providerCategoryIds: <String>[]),
          ],
          costs: const [],
          costItemById: const {},
          quotes: [
            QuoteRequest(
              id: 'q5',
              providerId: 'provider-q5',
              weddingPlanId: 'plan-1',
              status: 'SENT',
              lifecycleStatus: 'PENDING_PROVIDER',
              provider: const ProviderSummary(
                id: 'provider-q5',
                businessName: 'عطور الريان',
                ratingAverage: 0,
                ratingCount: 0,
              ),
              service: const MarketplaceService(
                id: 'service-oud',
                providerId: 'provider-q5',
                title: 'بخور وعود',
                category: ProviderCategory(id: 'cat-perfume', nameAr: 'عطور'),
                isActive: true,
              ),
            ),
          ],
        );
        expect(rows.map((row) => row.title), ['البخور', 'المزينة والنقاشة']);
        expect(rows.first.stage, 1);
        expect(rows.last.providerCategoryIds, ['cat-henna']);
      },
    );

    test('rows are the wedding services, with how far each got', () {
      final rows = buildProviderBoard(
        items: items,
        costs: const [
          (budgetCategoryId: 'hall', providerId: null, partyName: 'قاعة سبأ'),
        ],
        costItemById: const {},
        quotes: [
          _offer('q1', 'ضوء صنعاء', '550000'),
          _offer('q2', 'عدسة سبأ', '480000'),
          _offer('q9', 'خطة ثانية', '1', plan: 'plan-2'),
        ].where((quote) => quote.weddingPlanId == 'plan-1').toList(),
      );

      expect(rows.map((row) => row.title), ['القاعة', 'التصوير', 'القات']);
      expect(rows[0].stage, 4);
      expect(rows[0].detail, 'قاعة سبأ · خارج أعرست');
      expect(rows[1].stage, 2);
      expect(rows[1].detail, 'وصلك عرضان');
      expect(rows[1].waitingOffers, 2);
      expect(rows[2].stage, 0);
      expect(rows[2].detail, 'لم تبدأ');
      // المهر is not a service: no row.
      // Changed on purpose (Rashad 2026-11-18): booked of the plan's three
      // services, so the line says what is left.
      expect(providerBoardStatus(rows), facts('محجوز 1 من 3 · عرضان ينتظرانك'));
      // D205 (NEW-981): the server's items that take a provider are the
      // home's «1 من 2» (القات has no provider here); the tab says the same.
      expect(
        providerBoardStatus(rows, services: (booked: 1, total: 2)),
        facts('محجوز 1 من 2 · عرضان ينتظرانك'),
      );
    });

    // RA-MO-338 (Q-51 (أ), D80): a participant who works on the plan's
    // providers reads all of its bookings; the tab's line said only his own
    // («محجوز 1 من 3») while the card under it listed the plan's three.
    test(
      'a participant\'s line counts the plan\'s bookings, his offers his own',
      () {
        final rows = buildProviderBoard(
          items: items,
          costs: const [
            (budgetCategoryId: 'hall', providerId: null, partyName: 'قاعة سبأ'),
          ],
          costItemById: const {},
          quotes: [
            _offer('q1', 'ضوء صنعاء', '550000'),
            _offer('q2', 'عدسة سبأ', '480000'),
          ],
        );
        expect(
          participantBoardStatus(rows, planBooked: 3, planWaiting: 1),
          facts('محجوز 3 · ينتظر 1 · عرضان ينتظرانك'),
        );
        // Without the plan's bookings read yet, his own line stays.
        expect(
          participantBoardStatus(rows, planBooked: 0, planWaiting: 0),
          providerBoardStatus(rows),
        );
      },
    );

    // RA-MO-324 (D55): the board says «اخترت», «طلبت» and «ما بدأت» to the
    // reader in her own form.
    test('the board speaks to a bride in her own form', () {
      final bride = JourneyProfile.bride;
      final started = buildProviderBoard(
        items: items,
        costs: const [],
        costItemById: const {},
        quotes: [_waiting('q3', 'أ'), _waiting('q4', 'ب')],
        reader: bride,
      );
      expect(
        started.firstWhere((row) => row.key == 'photo').detail,
        'طلبتِ من اثنين · ينتظر الرد',
      );
      expect(started.firstWhere((row) => row.key == 'hall').detail, 'لم تبدئي');
      expect(providerBoardStatus(started, reader: bride), 'لم تحجزي شيئًا بعد');
      expect(providerBoardStatus(const [], reader: bride), 'اختاري مزوّديك');
      expect(providerBoardStatus(const []), 'اختر مزوّديك');
    });

    test('an accepted offer files under the item its cost went to', () {
      final rows = buildProviderBoard(
        items: items,
        costs: const [
          (
            budgetCategoryId: 'photo',
            providerId: 'provider-q1',
            partyName: null,
          ),
        ],
        costItemById: const {'cost-q1': 'photo'},
        quotes: [
          _accepted(booking: _booking('CONFIRMED')),
          _waiting('q3', 'مقوّت الروضة'),
        ],
      );
      final photo = rows.firstWhere((row) => row.key == 'photo');
      expect(photo.stage, 4);
      expect(photo.detail, startsWith('ضوء صنعاء · أكّدوا '));
      // The provider confirmed, not the reader: the bride reads the same
      // line. It read «أكّدي» to her, an order, and `startsWith('… أكّد')`
      // passed on it.
      final hers = buildProviderBoard(
        items: items,
        costs: const [],
        costItemById: const {'cost-q1': 'photo'},
        quotes: [_accepted(booking: _booking('CONFIRMED'))],
        reader: JourneyProfile.bride,
      );
      expect(hers.firstWhere((row) => row.key == 'photo').detail, photo.detail);
      // A request whose service matches no item gets its own row; here the
      // photo service matched, so the waiting one joined the photo row.
      expect(rows.where((row) => row.key.startsWith('category:')), isEmpty);
    });

    test('waiting requests and a requested booking read truthfully', () {
      final rows = buildProviderBoard(
        items: items,
        costs: const [],
        costItemById: const {},
        quotes: [_waiting('q3', 'أ'), _waiting('q4', 'ب')],
      );
      expect(
        rows.firstWhere((row) => row.key == 'photo').detail,
        'طلبت من اثنين · ينتظر الرد',
      );
      final booked = buildProviderBoard(
        items: items,
        costs: const [],
        costItemById: const {'cost-q1': 'photo'},
        quotes: [_accepted(booking: _booking('REQUESTED'))],
      );
      final photo = booked.firstWhere((row) => row.key == 'photo');
      expect(photo.stage, 3);
      expect(photo.detail, 'ضوء صنعاء · ينتظر تأكيده');
    });
  });

  testWidgets('f04 two offers side by side; choosing one asks for the booking', (
    tester,
  ) async {
    final h = await _pump(tester, [
      _offer('q1', 'ضوء صنعاء', '550000'),
      _offer('q2', 'عدسة سبأ', '480000'),
    ]);

    expect(find.text('قارن عروض التصوير'), findsOneWidget);
    expect(find.byKey(const ValueKey('requests-offer-q1')), findsOneWidget);
    expect(find.byKey(const ValueKey('requests-offer-q2')), findsOneWidget);
    expect(find.text('فيلم 10 دقائق'), findsNWidgets(2));
    expect(find.byKey(const ValueKey('requests-choose-note')), findsOneWidget);

    // The payment line is said once above the offers, not in each card.
    expect(find.text('يتفقون على الدفع معك مباشرة'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('requests-choose-q1')));
    await tester.pumpAndSettle();
    // It asks first, saying what choosing does: Q-55 (أ), D127, nothing
    // enters the money until the booking is asked for.
    expect(h.marketplace.acceptedQuoteIds, isEmpty);
    expect(find.textContaining('تختار ضوء صنعاء بـ550,000'), findsOneWidget);
    expect(
      find.text(
        'السعر يدخل في المال حين تطلب الحجز، ولا يمكنك اختيار عرض آخر لهذه الخدمة.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('يُضاف إلى مالك'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('requests-choose-confirm')));
    await tester.pumpAndSettle();

    expect(h.marketplace.acceptedQuoteIds, ['q1']);
    // Choosing wrote nothing in the money, so it is not read again.
    final loadsAfterChoosing = h.financeApi.summaryLoads;
    // f05 opens on the request's day, and says the price enters the money.
    expect(find.text('نطلب الحجز؟'), findsOneWidget);
    expect(find.byKey(const ValueKey('booking-no-payment')), findsOneWidget);
    // The amount keeps its currency on its line (no-break joins).
    expect(
      find.textContaining(
        RegExp(r'^يُضاف 550,000\s*\S*ر\.ي\S* إلى مالك اتفاقًا$'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('booking-request')));
    await tester.pumpAndSettle();
    expect(h.marketplace.bookingDays, [DateTime(2027, 1, 21)]);
    // The booking put the agreement in the money: it is read again.
    expect(h.financeApi.summaryLoads, greaterThan(loadsAfterChoosing));
  });

  // UX critique (the Sana'a bride): one tap on «اختاري هذا» put the amount
  // in her money as an agreement and took the choice from the other offers,
  // with nothing asked. «رجوع» leaves everything as it was.
  testWidgets('choosing asks the bride first; going back chooses nothing', (
    tester,
  ) async {
    final h = await _pump(tester, [
      _offer('q1', 'ضوء صنعاء', '550000'),
      _offer('q2', 'عدسة سبأ', '480000'),
    ], profile: JourneyProfile.bride);

    await tester.tap(find.byKey(const ValueKey('requests-choose-q2')));
    await tester.pumpAndSettle();
    expect(find.textContaining('تختارين عدسة سبأ بـ480,000'), findsOneWidget);
    expect(
      find.text(
        'السعر يدخل في المال حين تطلبين الحجز، ولا يمكنكِ اختيار عرض آخر لهذه الخدمة.',
      ),
      findsOneWidget,
    );
    expect(find.text('اختاري عدسة سبأ'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('requests-choose-back')));
    await tester.pumpAndSettle();
    expect(h.marketplace.acceptedQuoteIds, isEmpty);
    expect(find.text('نطلب الحجز؟'), findsNothing);
    expect(find.byKey(const ValueKey('requests-choose-q1')), findsOneWidget);
  });

  testWidgets('the delivery received speaks to the bride in her form', (
    tester,
  ) async {
    final delivered = MarketplaceBooking.fromJson({
      'id': 'booking-1',
      'quoteRequestId': 'q1',
      'providerId': 'provider-q1',
      'eventDate': '2025-01-21',
      'status': 'CONFIRMED',
      'lifecycleStatus': 'COMPLETED',
      'deliveredAt': '2025-02-01T10:00:00.000Z',
    });
    final h = await _pump(tester, [
      _accepted(booking: delivered),
    ], profile: JourneyProfile.bride);

    await tester.tap(
      find.byKey(const ValueKey('requests-confirm-delivery-q1')),
    );
    await tester.pump();
    expect(h.marketplace.confirmedDeliveries, ['q1']);
    expect(
      find.text('سُجّل أنكِ استلمتِ. لم يبقَ إلا تقييمهم.'),
      findsOneWidget,
    );
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  // RA-MO-334: an offer's price was written inside a left-to-right isolate,
  // which in an Arabic line puts «ر.ي» before the number the eye reads
  // first; every other money line writes the number, then the currency.
  testWidgets('f04 each offer\'s price reads number then currency, whole', (
    tester,
  ) async {
    await _pump(tester, [
      _offer('q1', 'ضوء صنعاء', '1250000'),
      _offer('q2', 'عدسة سبأ', '480000'),
    ]);

    expect(find.text('1,250,000\u00a0ر.ي'), findsOneWidget);
    expect(find.text('480,000\u00a0ر.ي'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('x10 the polite message goes first, then the offer is declined', (
    tester,
  ) async {
    final h = await _pump(tester, [_offer('q1', 'ضوء صنعاء', '550000')]);

    await tester.tap(find.byKey(const ValueKey('requests-decline-q1')));
    await tester.pumpAndSettle();
    expect(find.text('لا يناسبك العرض؟'), findsOneWidget);
    expect(find.text('بندك لا يُذكر'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('decline-reason-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('decline-send')));
    await tester.pumpAndSettle();

    expect(h.chat.sent.single, contains('اخترنا مزوّدًا آخر'));
    expect(h.marketplace.rejectedQuoteIds, ['q1']);
  });

  testWidgets('x10 nothing is declined when the message did not arrive', (
    tester,
  ) async {
    final h = await _pump(tester, [
      _offer('q1', 'ضوء صنعاء', '550000'),
    ], chatFails: true);

    await tester.tap(find.byKey(const ValueKey('requests-decline-q1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('decline-send')));
    await tester.pumpAndSettle();

    expect(h.marketplace.rejectedQuoteIds, isEmpty);
    expect(find.text('لم تصل رسالتك. أعد المحاولة.'), findsOneWidget);
  });

  testWidgets('x10 a refused decline keeps the words and sends them once', (
    tester,
  ) async {
    final marketplace = _Marketplace([_offer('q1', 'ضوء صنعاء', '550000')])
      ..refuseDeclines = 1;
    final h = await _pump(tester, const [], marketplace: marketplace);

    await tester.tap(find.byKey(const ValueKey('requests-decline-q1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('decline-edit')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('decline-message')),
        matching: find.byType(EditableText),
      ),
      'شكرًا لكم، لقينا قاعة أقرب',
    );
    await tester.tap(find.byKey(const ValueKey('decline-send')));
    await tester.pumpAndSettle();

    // The message arrived, the decline did not: the sheet stays with the
    // groom's own words.
    expect(h.chat.sent, ['شكرًا لكم، لقينا قاعة أقرب']);
    expect(h.marketplace.rejectedQuoteIds, isEmpty);
    expect(find.text('لا يناسبك العرض؟'), findsOneWidget);
    expect(find.text('شكرًا لكم، لقينا قاعة أقرب'), findsOneWidget);

    // Trying again records the decline without a second message.
    await tester.tap(find.byKey(const ValueKey('decline-send')));
    await tester.pumpAndSettle();
    expect(h.chat.sent, hasLength(1));
    expect(h.marketplace.rejectedQuoteIds, ['q1']);
    expect(find.text('لا يناسبك العرض؟'), findsNothing);
  });

  // RA-MO-257: closing the sheet forgot that the message arrived, so the
  // sheet opened again sent the polite message a second time.
  testWidgets('x10 the sheet opened again does not send the message twice', (
    tester,
  ) async {
    final marketplace = _Marketplace([_offer('q1', 'ضوء صنعاء', '550000')])
      ..refuseDeclines = 1;
    final h = await _pump(tester, const [], marketplace: marketplace);

    await tester.tap(find.byKey(const ValueKey('requests-decline-q1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('decline-send')));
    await tester.pumpAndSettle();
    expect(h.chat.sent, hasLength(1));
    expect(h.marketplace.rejectedQuoteIds, isEmpty);

    tester.state<NavigatorState>(find.byType(Navigator).last).pop();
    await tester.pumpAndSettle();
    expect(find.text('لا يناسبك العرض؟'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('requests-decline-q1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('decline-send')));
    await tester.pumpAndSettle();

    expect(h.chat.sent, hasLength(1));
    expect(h.marketplace.rejectedQuoteIds, ['q1']);
    // And the message went with a key, so a lost answer is not a second one.
    expect(h.chat.keys.single, startsWith('decline-offer-q1-'));
  });

  testWidgets('waiting and expired requests: no decisions, ask again', (
    tester,
  ) async {
    await _pump(tester, [
      _waiting('q3', 'مزود ينتظر'),
      _offer('q4', 'عدسة سبأ', '350000', expired: true),
    ]);

    expect(find.byKey(const ValueKey('requests-waiting-q3')), findsOneWidget);
    expect(find.byKey(const ValueKey('requests-choose-q3')), findsNothing);
    expect(find.byKey(const ValueKey('requests-expired-q4')), findsOneWidget);
    expect(find.byKey(const ValueKey('requests-choose-q4')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('requests-new-q4')));
    await tester.pumpAndSettle();
    expect(find.text('opened /providers/provider-q4/quote'), findsOneWidget);
  });

  // A request sent today read «طلبت 6 ديسمبر» on a phone that same day
  // (2026-12-06); the bookings page already said «اليوم».
  testWidgets('a waiting request says «اليوم» and «أمس»', (tester) async {
    pinAppClock(DateTime(2026, 12, 6, 12));
    addTearDown(resetAppClock);
    QuoteRequest sent(String id, DateTime at) {
      final base = _waiting(id, 'مزود $id');
      return QuoteRequest(
        id: base.id,
        providerId: base.providerId,
        weddingPlanId: base.weddingPlanId,
        status: base.status,
        lifecycleStatus: base.lifecycleStatus,
        provider: base.provider,
        service: base.service,
        createdAt: at,
      );
    }

    await _pump(tester, [
      sent('t', DateTime(2026, 12, 6, 9)),
      sent('y', DateTime(2026, 12, 5, 20)),
      sent('o', DateTime(2026, 11, 30, 9)),
    ]);

    expect(find.text('طلبت اليوم · ينتظر الرد'), findsOneWidget);
    expect(find.text('طلبت أمس · ينتظر الرد'), findsOneWidget);
    expect(find.text('طلبت 30 نوفمبر · ينتظر الرد'), findsOneWidget);
  });

  testWidgets('the earlier list says who said no, and a request past its '
      'seven days has ended', (tester) async {
    QuoteRequest bare(
      String id,
      String provider, {
      required String status,
      required String lifecycle,
      DateTime? expiresAt,
    }) => QuoteRequest(
      id: id,
      providerId: 'provider-$id',
      weddingPlanId: 'plan-1',
      status: status,
      lifecycleStatus: lifecycle,
      provider: ProviderSummary(
        id: 'provider-$id',
        businessName: provider,
        ratingAverage: 0,
        ratingCount: 0,
      ),
      service: _photo,
      expiresAt: expiresAt,
    );
    await _pump(tester, [
      _offer(
        'q5',
        'عدسة سبأ',
        '350000',
        lifecycle: 'REJECTED',
        offerStatus: 'REJECTED',
      ),
      bare('q6', 'استوديو الريان', status: 'REJECTED', lifecycle: 'REJECTED'),
      bare(
        'q7',
        'ستوديو النور',
        status: 'SENT',
        lifecycle: 'PENDING_PROVIDER',
        expiresAt: appNow().subtract(const Duration(minutes: 1)),
      ),
    ]);

    Finder line(String id, String text) => find.descendant(
      of: find.byKey(ValueKey('requests-earlier-$id')),
      matching: find.text(text),
    );
    // He rejected their offer; they declined his request.
    expect(line('q5', 'اعتذرت عن عرضهم'), findsOneWidget);
    expect(line('q6', 'اعتذروا عن الطلب'), findsOneWidget);
    // Past its deadline the server takes no answer: ended, not waiting.
    expect(line('q7', 'لم يردّوا خلال 7 أيام'), findsOneWidget);
    expect(find.byKey(const ValueKey('requests-waiting-q7')), findsNothing);
  });

  testWidgets(
    'RA-BE-46: «ما حضرنا» from the provider asks for a review, other reasons send to support',
    (tester) async {
      MarketplaceBooking notHappened(String reason) =>
          MarketplaceBooking.fromJson({
            'id': 'booking-1',
            'quoteRequestId': 'q1',
            'providerId': 'provider-q1',
            'eventDate': '2027-01-21',
            'status': 'CONFIRMED',
            'lifecycleStatus': 'NOT_HAPPENED',
            'notHappenedReason': reason,
          });

      await _pump(tester, [
        _accepted(booking: notHappened('WE_DID_NOT_ATTEND')),
      ]);
      expect(find.textContaining('قالوا إنهم لم يحضروا'), findsOneWidget);
      expect(find.textContaining('كلّم الدعم'), findsNothing);

      await _pump(tester, [
        _accepted(booking: notHappened('CUSTOMER_NO_SHOW')),
      ]);
      expect(
        find.text('سجّلوا أن الحجز لم يتمّ. إن كانت عندك ملاحظة فكلّم الدعم.'),
        findsOneWidget,
      );
    },
  );

  // NEW-968: a helper working on محمد's providers read «يوم عرسك» of a
  // wedding that is not his.
  testWidgets('NEW-968 a participant is told of the wedding\'s day, not '
      '«يوم عرسك»', (tester) async {
    final participant = JourneyProfile.of(
      planPersona: 'GROOM',
      readerFeminine: false,
      readerIsOwner: false,
    );
    await _pump(tester, [
      _offer('q1', 'ضوء صنعاء', '550000'),
    ], profile: participant);
    expect(
      find.text(
        'حين تختار، تطلب منهم حجز يوم العرس، وحين تطلب الحجز يدخل السعر في المال.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('عرسك'), findsNothing);

    await _pump(tester, [_accepted()], profile: participant);
    expect(find.text('بقي أن تطلب منهم حجز يوم العرس'), findsOneWidget);
    expect(find.textContaining('عرسك'), findsNothing);
  });

  testWidgets('the chosen provider: book, see the cost in money', (
    tester,
  ) async {
    final h = await _pump(tester, [_accepted()]);

    expect(find.text('بقي أن تطلب منهم حجز يوم عرسك'), findsOneWidget);
    // UX critique: the price alone; what is paid and left of its agreement
    // in the money is said under it.
    final paid = find.byKey(const ValueKey('requests-chosen-paid-q1'));
    expect(paid, findsOneWidget);
    expect(
      tester.widget<Text>(paid).data,
      startsWith(facts('لم يُدفع شيء بعد · المتبقي 550,000\u{a0}ر.ي')),
    );
    await tester.tap(find.byKey(const ValueKey('requests-book-q1')));
    await tester.pumpAndSettle();
    // Its agreement is already in the money: nothing more is added.
    expect(find.byKey(const ValueKey('booking-adds-agreement')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('booking-other-day')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('booking-request')));
    await tester.pumpAndSettle();
    expect(h.marketplace.bookingDays, [DateTime(2027, 1, 22)]);

    await tester.tap(find.byKey(const ValueKey('requests-view-cost-q1')));
    await tester.pumpAndSettle();
    expect(find.textContaining('cost-q1'), findsOneWidget);
  });

  testWidgets('a requested booking waits for them and can be withdrawn', (
    tester,
  ) async {
    await _pump(tester, [_accepted(booking: _booking('REQUESTED'))]);

    expect(find.text('ينتظر تأكيدهم'), findsOneWidget);
    expect(find.text('ألغِ الطلب'), findsOneWidget);
    expect(find.byKey(const ValueKey('requests-book-q1')), findsNothing);
  });

  testWidgets(
    'a confirmed booking can be cancelled after seeing what happens',
    (tester) async {
      final h = await _pump(tester, [
        _accepted(booking: _booking('CONFIRMED')),
      ]);

      expect(find.text('محجوز'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('requests-cancel-booking-q1')),
      );
      await tester.pumpAndSettle();
      expect(find.text('يصلهم خبر الإلغاء'), findsOneWidget);
      // Q-56 (أ), D127: the same sheet asks what happens to the agreement;
      // nothing goes before an answer.
      expect(find.text('احذف الاتفاق من المال'), findsOneWidget);
      expect(find.text('أبقِه'), findsOneWidget);
      expect(find.text('دفعت عربونًا أو تريد متابعته'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('requests-cancel-booking-confirm')),
      );
      await tester.pumpAndSettle();
      expect(h.marketplace.cancelledBookings, isEmpty);

      await tester.tap(
        find.byKey(const ValueKey('requests-cancel-agreement-keep')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('requests-cancel-booking-confirm')),
      );
      await tester.pumpAndSettle();
      expect(h.marketplace.cancelledBookings, ['q1']);
      expect(h.financeApi.deletedCosts, isEmpty, reason: 'kept in the money');
    },
  );

  testWidgets(
    'Q-56: cancelling, the bride takes the agreement out of her money',
    (tester) async {
      final h = await _pump(tester, [
        _accepted(booking: _booking('CONFIRMED')),
      ], profile: JourneyProfile.bride);

      await tester.tap(
        find.byKey(const ValueKey('requests-cancel-booking-q1')),
      );
      await tester.pumpAndSettle();
      expect(find.text('احذفي الاتفاق من المال'), findsOneWidget);
      expect(find.text('أبقيه'), findsOneWidget);
      expect(find.text('دفعتِ عربونًا أو تريدين متابعته'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('requests-cancel-agreement-remove')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('requests-cancel-booking-confirm')),
      );
      await tester.pumpAndSettle();
      expect(h.marketplace.cancelledBookings, ['q1']);
      expect(h.financeApi.deletedCosts, ['cost-q1']);
    },
  );

  testWidgets('Q-56: an agreement with payments stays, and the sheet says why', (
    tester,
  ) async {
    final h = await _pump(tester, [
      _accepted(booking: _booking('CONFIRMED')),
    ], costPaid: '100000');

    await tester.tap(find.byKey(const ValueKey('requests-cancel-booking-q1')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('requests-cancel-agreement-remove')),
      findsNothing,
    );
    expect(
      find.text(
        'الاتفاق يبقى في المال لأن عليه دفعات مسجّلة. إن أعادوا لك شيئًا، فسجّله من هناك.',
      ),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey('requests-cancel-booking-confirm')),
    );
    await tester.pumpAndSettle();
    expect(h.marketplace.cancelledBookings, ['q1']);
    expect(h.financeApi.deletedCosts, isEmpty);
  });

  // Q-65 (أ), D127: the booking request puts the agreement in the money, so
  // the server asks for the money right; the button is not offered without
  // it, and the card says who can.
  testWidgets(
    'Q-65: a helper without the money right is not offered «اطلب الحجز»',
    (tester) async {
      await _pump(tester, [_accepted()], managesMoney: false);

      expect(find.byKey(const ValueKey('requests-book-q1')), findsNothing);
      expect(
        find.text(
          'طلب الحجز يضيف اتفاقه في المال، فهو عند صاحب الخطة أو من يدير مالها.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('after the day, the groom rates the provider', (tester) async {
    await _pump(tester, [
      _accepted(booking: _booking('CONFIRMED', lifecycle: 'COMPLETED')),
    ]);

    // The server cancels only before the day, so a finished booking has no
    // cancel to offer.
    expect(
      find.byKey(const ValueKey('requests-cancel-booking-q1')),
      findsNothing,
    );
    // D21: rating happens on «قيّم مزودينك» (g04), not in a sheet here.
    await tester.tap(find.byKey(const ValueKey('requests-rate-q1')));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'opened /wedding-plans/plan-1/providers/reviews?provider=provider-q1',
      ),
      findsOneWidget,
    );
  });

  // RA-MO-246: the card said «قالوا إنهم ما حضروا. قيّمهم» and gave no way
  // to do it; the server takes exactly this review (RA-BE-46).
  testWidgets('their own absence leaves a way to rate them', (tester) async {
    await _pump(tester, [
      _accepted(
        booking: _booking(
          'CONFIRMED',
          lifecycle: 'NOT_HAPPENED',
          notHappenedReason: 'WE_DID_NOT_ATTEND',
        ),
      ),
    ]);

    expect(find.textContaining('قالوا إنهم لم يحضروا'), findsOneWidget);
    expect(find.byKey(const ValueKey('requests-rate-q1')), findsOneWidget);
    // The day has passed: the server would refuse a cancel.
    expect(
      find.byKey(const ValueKey('requests-cancel-booking-q1')),
      findsNothing,
    );
  });

  testWidgets('any other «ما صار» closes the review', (tester) async {
    await _pump(tester, [
      _accepted(
        booking: _booking(
          'CONFIRMED',
          lifecycle: 'NOT_HAPPENED',
          notHappenedReason: 'CUSTOMER_CANCELLED',
        ),
      ),
    ]);

    expect(find.byKey(const ValueKey('requests-rate-q1')), findsNothing);
  });

  // RA-MO-248: choosing makes a money item, so the server asks for the
  // money right. The button was shown to every providers manager and the
  // server then refused; and an amount the server kept back read «بدون
  // مبلغ», a false word about the offer.
  testWidgets('a reader without the money right is not offered «اختر هذا»', (
    tester,
  ) async {
    await _pump(tester, [
      _offer('q1', 'ضوء صنعاء', '550000'),
    ], managesMoney: false);

    expect(find.byKey(const ValueKey('requests-choose-q1')), findsNothing);
    expect(find.byKey(const ValueKey('requests-choose-note')), findsNothing);
    expect(
      find.byKey(const ValueKey('requests-choose-by-money')),
      findsOneWidget,
    );
    // Saying no and talking to them need no money right.
    expect(find.byKey(const ValueKey('requests-decline-q1')), findsOneWidget);
    expect(find.byKey(const ValueKey('requests-chat-q1')), findsOneWidget);
  });

  testWidgets('an amount kept from the reader is not «بدون مبلغ»', (
    tester,
  ) async {
    await _pump(
      tester,
      [_offer('q1', 'ضوء صنعاء', null)],
      // Without the money there are no items: the page finds its request.
      itemKey: null,
      quoteId: 'q1',
      seesMoney: false,
      managesMoney: false,
    );

    expect(find.text('بلا مبلغ'), findsNothing);
    expect(
      find.byKey(const ValueKey('requests-offer-amount-hidden-q1')),
      findsOneWidget,
    );
  });

  testWidgets('a notification opens its request without knowing the row', (
    tester,
  ) async {
    await _pump(
      tester,
      [_offer('q1', 'ضوء صنعاء', '550000'), _waiting('q3', 'مزود ثاني')],
      itemKey: null,
      quoteId: 'q3',
    );
    expect(find.byKey(const ValueKey('requests-waiting-q3')), findsOneWidget);
    expect(find.byKey(const ValueKey('requests-offer-q1')), findsOneWidget);
  });

  // R12: a second «اختر هذا» would put a second agreement on the same item.
  testWidgets('a service already chosen offers no second choice', (
    tester,
  ) async {
    await _pump(tester, [
      _offer('q1', 'ضوء صنعاء', '550000', lifecycle: 'ACCEPTED'),
      _offer('q2', 'عدسة سبأ', '480000'),
    ]);

    expect(find.byKey(const ValueKey('requests-offer-q2')), findsOneWidget);
    expect(find.byKey(const ValueKey('requests-choose-q2')), findsNothing);
    expect(find.byKey(const ValueKey('requests-decline-q2')), findsOneWidget);
  });

  // R15: the notification can be the first thing opened, before the
  // providers tab ever read the plan's requests.
  testWidgets('a notification opened first loads its offer', (tester) async {
    final marketplace = _Marketplace(
      const [],
      toLoad: [_offer('q1', 'ضوء صنعاء', '550000')],
      holdLoad: true,
    );
    await _pump(
      tester,
      const [],
      itemKey: null,
      quoteId: 'q1',
      marketplace: marketplace,
      settle: false,
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('requests-empty')), findsNothing);

    marketplace.finishLoad();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('requests-offer-q1')), findsOneWidget);
    expect(find.byKey(const ValueKey('requests-empty')), findsNothing);
  });

  testWidgets('a failed load offers a retry, it never reads as empty', (
    tester,
  ) async {
    final marketplace = _Marketplace(
      const [],
      toLoad: [_offer('q1', 'ضوء صنعاء', '550000')],
      failLoads: 1,
    );
    await _pump(
      tester,
      const [],
      itemKey: null,
      quoteId: 'q1',
      marketplace: marketplace,
    );
    expect(find.byKey(const ValueKey('requests-empty')), findsNothing);

    await tester.tap(find.text('أعد المحاولة'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('requests-offer-q1')), findsOneWidget);
  });

  testWidgets('offers stay readable at 320px and 1.3 text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = appTextScaler(
      1.3,
    ).scale(1);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(tester, [
      _offer('q1', 'ضوء صنعاء', '550000'),
      _offer('q2', 'عدسة سبأ', '480000'),
    ], width: 320);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('requests-choose-q2')), findsOneWidget);
  });
}

class _Harness {
  _Harness(this.marketplace, this.finance, this.financeApi, this.chat);

  final _Marketplace marketplace;
  final FinanceProvider finance;
  final _Finance financeApi;
  final _Chat chat;
}

Future<_Harness> _pump(
  WidgetTester tester,
  List<QuoteRequest> quotes, {
  String? itemKey = 'photo',
  String? quoteId,
  bool chatFails = false,
  double width = 420,
  _Marketplace? marketplace,
  bool settle = true,
  bool seesMoney = true,
  bool managesMoney = true,
  JourneyProfile? profile,
  String costPaid = '0',
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 1400);
  addTearDown(tester.view.reset);
  marketplace ??= _Marketplace(quotes);
  final financeApi = _Finance(costPaid: costPaid);
  final finance = FinanceProvider(financeApi);
  await finance.loadMoney(
    'plan-1',
    canViewMoney: seesMoney,
    canManageMoney: managesMoney,
  );
  final chat = _Chat(fails: chatFails);
  final router = GoRouter(
    initialLocation: '/requests',
    routes: [
      GoRoute(
        path: '/requests',
        builder: (context, state) => ProviderRequestsScreen(
          weddingPlanId: 'plan-1',
          itemKey: itemKey,
          quoteId: quoteId,
          pickDay: (context, initial) async => DateTime(2027, 1, 22),
        ),
      ),
    ],
    errorBuilder: (context, state) =>
        Scaffold(body: Text('opened ${state.uri}')),
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ProviderMarketplaceProvider>.value(
          value: marketplace,
        ),
        ChangeNotifierProvider<FinanceProvider>.value(value: finance),
        Provider<ChatApi>.value(value: chat),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: profile == null
              ? child!
              : JourneyProfileScope(profile: profile, child: child!),
        ),
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
  return _Harness(marketplace, finance, financeApi, chat);
}

class _Marketplace extends ProviderMarketplaceProvider {
  _Marketplace(
    List<QuoteRequest> quotes, {
    List<QuoteRequest> toLoad = const [],
    bool holdLoad = false,
    int failLoads = 0,
  }) : _quotes = List.of(quotes),
       _toLoad = List.of(toLoad),
       _held = holdLoad ? Completer<void>() : null,
       _failLoads = failLoads,
       super(MarketplaceApi(ApiClient(tokenProvider: () async => null)));

  final List<QuoteRequest> _quotes;
  final List<QuoteRequest> _toLoad;
  final Completer<void>? _held;
  int _failLoads;
  String? _loadError;
  final acceptedQuoteIds = <String>[];
  final rejectedQuoteIds = <String>[];
  final bookingDays = <DateTime?>[];
  final cancelledBookings = <String>[];
  final reviews = <String>[];

  @override
  List<QuoteRequest> get quoteRequests => _quotes;

  @override
  bool get isSubmitting => false;

  void finishLoad() => _held?.complete();

  @override
  String? get quoteRequestsErrorMessage => _loadError;

  /// As the real provider: nothing comes back until the account's scope is
  /// set.
  @override
  Future<void> loadScopedQuoteRequests() async {
    if (!includesAccountData) return;
    await _held?.future;
    if (_failLoads > 0) {
      _failLoads -= 1;
      _loadError = 'ما قدرنا نوصل للخادم.';
    } else {
      _loadError = null;
      _quotes.addAll(_toLoad);
      _toLoad.clear();
    }
    notifyListeners();
  }

  @override
  Future<bool> acceptQuote(QuoteRequest quote) async {
    acceptedQuoteIds.add(quote.id);
    return true;
  }

  /// How many declines the server refuses before taking one.
  int refuseDeclines = 0;

  @override
  Future<bool> rejectQuote(QuoteRequest quote, {String? reason}) async {
    if (refuseDeclines > 0) {
      refuseDeclines -= 1;
      return false;
    }
    rejectedQuoteIds.add(quote.id);
    return true;
  }

  @override
  Future<bool> requestBooking(QuoteRequest quote, {DateTime? eventDate}) async {
    bookingDays.add(eventDate);
    return true;
  }

  @override
  Future<bool> cancelBooking(QuoteRequest quote) async {
    cancelledBookings.add(quote.id);
    return true;
  }

  final confirmedDeliveries = <String>[];

  @override
  Future<bool> confirmBookingDelivery(QuoteRequest quote) async {
    confirmedDeliveries.add(quote.id);
    return true;
  }

  @override
  Future<String?> reviewProvider({
    required String providerId,
    required int rating,
    String? comment,
  }) async {
    reviews.add('$providerId:$rating:${comment ?? ''}');
    return null;
  }
}

class _Chat extends ChatApi {
  _Chat({required this.fails})
    : super(ApiClient(tokenProvider: () async => null));

  final bool fails;
  final sent = <String>[];
  final keys = <String?>[];

  @override
  Future<ChatConversation> conversationForQuote(String quoteRequestId) async {
    if (fails) throw StateError('offline');
    return ChatConversation.fromJson({
      'id': 'conversation-$quoteRequestId',
      'weddingPlanId': 'plan-1',
      'providerId': 'provider-$quoteRequestId',
    });
  }

  @override
  Future<ChatMessage> send(
    String conversationId, {
    required String body,
    List<Object> attachments = const [],
    String? clientRequestId,
  }) async {
    sent.add(body);
    keys.add(clientRequestId);
    return ChatMessage.fromJson({
      'id': 'm1',
      'conversationId': conversationId,
      'body': body,
      'createdAt': '2026-10-23T10:00:00.000Z',
    });
  }
}

class _Finance extends FinanceApi {
  _Finance({this.costPaid = '0'})
    : super(ApiClient(tokenProvider: () async => null));

  /// What is paid on the offer's agreement (Q-56).
  final String costPaid;
  int summaryLoads = 0;
  final deletedCosts = <String>[];

  @override
  Future<void> deleteCost(WeddingCost cost) async {
    deletedCosts.add(cost.id);
  }

  @override
  Future<MoneySummary> getMoneySummary(String planId) async {
    summaryLoads += 1;
    return const MoneySummary(
      planId: 'plan-1',
      categories: [
        MoneyCategorySummary(
          categoryId: 'photo',
          name: 'التصوير',
          allocatedAmount: '600000',
          confirmedCost: '0',
          outstanding: '0',
          costsCount: 0,
          // G40: the server lists the photo kind under this item.
          providerCategoryIds: ['cat-photo'],
        ),
      ],
    );
  }

  @override
  Future<FinancePage<WeddingCost>> getCosts(
    String planId, {
    int page = 1,
    int limit = 30,
    String? status,
    String? categoryId,
    String? search,
    String? payer,
  }) async => FinancePage(
    items: [
      WeddingCost(
        id: 'cost-q1',
        weddingPlanId: 'plan-1',
        budgetCategoryId: 'photo',
        title: 'صور وفيديو',
        totalAmount: '550000',
        paidAmount: costPaid,
        remainingAmount: '${550000 - int.parse(costPaid)}',
        status: costPaid == '0' ? 'OPEN' : 'PARTIALLY_PAID',
        providerId: 'provider-q1',
      ),
    ],
    page: 1,
    pageSize: 30,
    total: 1,
    totalPages: 1,
  );

  @override
  Future<FinancePage<CostPayment>> getPlanPayments(
    String planId, {
    int page = 1,
    int limit = 30,
  }) async => const FinancePage(
    items: [],
    page: 1,
    pageSize: 30,
    total: 0,
    totalPages: 1,
  );

  @override
  Future<List<PaymentSchedule>> getDuePaymentSchedules(String planId) async =>
      const [];
}
