import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:dio/dio.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/core/utils/app_clock.dart';
import 'package:aarast_mobile/core/utils/money_formatters.dart';
import 'package:aarast_mobile/features/account_contexts/data/account_contexts_api.dart';
import 'package:aarast_mobile/features/account_contexts/models/account_context.dart';
import 'package:aarast_mobile/features/account_contexts/providers/account_context_controller.dart';
import 'package:aarast_mobile/features/auth/data/auth_repository.dart';
import 'package:aarast_mobile/core/session/safe_user.dart';
import 'package:aarast_mobile/features/auth/providers/auth_controller.dart';
import 'package:aarast_mobile/features/finance/data/finance_api.dart';
import 'package:aarast_mobile/features/finance/models/budget_category.dart';
import 'package:aarast_mobile/features/finance/models/cost_draft_intent.dart';
import 'package:aarast_mobile/features/finance/models/wedding_cost.dart';
import 'package:aarast_mobile/features/finance/providers/finance_provider.dart';
import 'package:aarast_mobile/features/marketplace/models/provider_budget_match_intent.dart';
import 'package:aarast_mobile/features/marketplace/data/marketplace_api.dart';
import 'package:aarast_mobile/features/marketplace/models/marketplace_models.dart';
import 'package:aarast_mobile/features/marketplace/providers/marketplace_provider.dart';
import 'package:aarast_mobile/features/marketplace/screens/provider_marketplace_screen.dart';
import 'package:aarast_mobile/features/onboarding/data/guest_onboarding_storage.dart';
import 'package:aarast_mobile/features/onboarding/models/guest_onboarding_draft.dart';
import 'package:aarast_mobile/features/onboarding/models/wedding_location_draft.dart';
import 'package:aarast_mobile/features/wedding_plans/data/wedding_plans_api.dart';
import 'package:aarast_mobile/features/wedding_plans/models/plan_read_view.dart';
import 'package:aarast_mobile/features/wedding_plans/models/wedding_plan.dart';
import 'package:aarast_mobile/features/wedding_plans/providers/plan_read_view_provider.dart';
import 'package:aarast_mobile/features/wedding_plans/providers/wedding_plans_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/screen_reader.dart';
import 'package:go_router/go_router.dart';
import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/preview_fonts.dart';
import '../account_contexts/account_context_test_data.dart';
import '../../support/app_route_table.dart';
import '../../support/app_text_scale.dart';
import '../../support/facts.dart';

QuoteRequest _receivedQuote() => QuoteRequest(
  id: 'quote-1',
  providerId: 'provider-1',
  weddingPlanId: 'plan-1',
  status: 'RESPONDED',
  lifecycleStatus: 'RECEIVED',
  guestCount: 400,
  eventDate: DateTime(2026, 8, 31),
  location: const WeddingLocationDraft(cityOrDistrict: 'صنعاء'),
  message: 'نحتاج تغطية يوم كامل.',
  provider: ProviderSummary(
    id: 'provider-1',
    businessName: 'قاعة الثريا',
    ratingAverage: 0,
    ratingCount: 0,
  ),
  service: MarketplaceService(
    id: 'service-1',
    providerId: 'provider-1',
    title: 'تصوير فوتوغرافي',
    isActive: true,
  ),
  offers: [
    QuoteOffer(
      id: 'offer-1',
      status: 'PENDING',
      amount: '280000',
      currency: 'YER',
      message: 'تغطية كاملة ليوم الزفاف مع ألبوم مطبوع.',
    ),
  ],
);

QuoteRequest _acceptedQuote() => const QuoteRequest(
  id: 'quote-2',
  providerId: 'provider-1',
  weddingPlanId: 'plan-1',
  status: 'ACCEPTED',
  lifecycleStatus: 'ACCEPTED',
  provider: ProviderSummary(
    id: 'provider-1',
    businessName: 'قاعة الثريا',
    ratingAverage: 0,
    ratingCount: 0,
  ),
  offers: [
    QuoteOffer(
      id: 'offer-2',
      status: 'ACCEPTED',
      amount: '450000',
      currency: 'YER',
    ),
  ],
  costSuggestion: QuoteCostSuggestion(
    providerId: 'provider-1',
    providerName: 'قاعة الثريا',
    quotedAmount: '450000',
    currency: 'YER',
    suggestedAction: 'VIEW_COST',
    automaticCostCreated: true,
    quoteOfferId: 'offer-2',
    costId: 'cost-from-offer-2',
    availableActions: ['VIEW_COST'],
  ),
);

QuoteRequest _waitingQuote(String id) => QuoteRequest(
  id: id,
  providerId: 'provider-$id',
  weddingPlanId: 'plan-1',
  status: 'SENT',
  lifecycleStatus: 'PENDING_PROVIDER',
  provider: ProviderSummary(
    id: 'provider-$id',
    businessName: 'مزود $id',
    ratingAverage: 0,
    ratingCount: 0,
  ),
);

QuoteRequest _archivedPlanQuote() => const QuoteRequest(
  id: 'quote-archived',
  providerId: 'provider-archived',
  weddingPlanId: 'plan-archived',
  status: 'SENT',
  lifecycleStatus: 'PENDING_PROVIDER',
  provider: ProviderSummary(
    id: 'provider-archived',
    businessName: 'مزود الخطة المؤرشفة',
    ratingAverage: 0,
    ratingCount: 0,
  ),
);

QuoteRequest _terminalQuote(String id, String status) => QuoteRequest(
  id: id,
  providerId: 'provider-$id',
  weddingPlanId: 'plan-1',
  status: status,
  lifecycleStatus: status,
);

/// NEW-968: the groom's brother helping with محمد's plan.
final _participant = JourneyProfile.of(
  planPersona: 'GROOM',
  readerFeminine: false,
  readerIsOwner: false,
);

/// His path in plan-1: he works on the providers; the money and the plan's
/// details as the case says.
AccountContext _helperPath({required bool seesMoney, bool editsPlan = false}) {
  final json = accountContextJson(
    role: AccountContextRole.contributor,
    planId: 'plan-1',
    persona: AccountContextPersona.groom,
  );
  final permissions = Map<String, dynamic>.from(json['permissions'] as Map)
    ..['canManageProviders'] = true
    ..['canEditPlan'] = editsPlan
    ..['canViewMoney'] = seesMoney;
  return AccountContext.fromJson({
    ...json,
    'permissions': permissions,
    'memberRole': 'HELPER',
  });
}

void main() {
  setUpAll(loadPreviewAppFonts);

  testWidgets('f01 the plan opens on طلباتي with each service and its stage', (
    tester,
  ) async {
    final state = _FakeMarketplaceProvider(
      quoteRequests: [_receivedQuote(), _waitingQuote('quote-waiting')],
    );

    await _pump(tester, state);

    expect(find.byKey(const ValueKey('providers-tabs')), findsOneWidget);
    expect(find.text('خدمات عرسك'), findsOneWidget);
    // Money is not loaded here, so the request names its own service.
    final row = find.byKey(
      const ValueKey('provider-board-category:قاعة الثريا'),
    );
    expect(row, findsOneWidget);
    expect(find.text('وصلك عرض'), findsOneWidget);
    expect(find.text(facts('عرض ينتظرك')), findsOneWidget);

    await tester.tap(find.text('افتح العرض'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('requests /wedding-plans/plan-1/providers/requests'),
      findsOneWidget,
    );
  });

  testWidgets('the board leaves out requests of an archived or other plan', (
    tester,
  ) async {
    final state = _FakeMarketplaceProvider(
      quoteRequests: [_receivedQuote(), _archivedPlanQuote()],
    );

    await _pump(tester, state);

    expect(find.text('مزود الخطة المؤرشفة'), findsNothing);
    expect(find.textContaining('مزود الخطة المؤرشفة'), findsNothing);
  });

  testWidgets('the status line counts offers and bookings truthfully', (
    tester,
  ) async {
    final state = _FakeMarketplaceProvider(
      quoteRequests: [
        _waitingQuote('quote-waiting'),
        _receivedQuote(),
        _acceptedQuote(),
        _terminalQuote('quote-rejected-no-offer', 'REJECTED'),
        _terminalQuote('quote-cancelled', 'CANCELLED'),
      ],
    );

    await _pump(tester, state);

    // One offer waits; nothing is booked yet; ended requests count for
    // nothing.
    expect(find.text(facts('عرض ينتظرك')), findsOneWidget);
    // A space or the no-break space a facts line puts there.
    expect(find.textContaining(RegExp(r'محجوز\s\d')), findsNothing);
  });

  group('x09 hard cases', () {
    QuoteRequest band(
      String id,
      String status, {
      String provider = 'الفنان أيمن القاضي',
      DateTime? updatedAt,
      DateTime? rejectedAt,
      List<QuoteOffer> offers = const [],
      String? lifecycle,
    }) => QuoteRequest(
      id: id,
      providerId: 'provider-$id',
      weddingPlanId: 'plan-1',
      status: status,
      lifecycleStatus: lifecycle ?? status,
      offers: offers,
      provider: ProviderSummary(
        id: 'provider-$id',
        businessName: provider,
        ratingAverage: 0,
        ratingCount: 0,
      ),
      service: const MarketplaceService(
        id: 'service-band',
        providerId: 'provider-band',
        title: 'زفة',
        category: ProviderCategory(id: 'cat-band', nameAr: 'الفنان والفرقة'),
        isActive: true,
      ),
      updatedAt: updatedAt,
      rejectedAt: rejectedAt,
    );

    testWidgets('a decline with nothing else going offers alternatives', (
      tester,
    ) async {
      final now = appNow();
      await _pump(
        tester,
        openRequests: true,
        _FakeMarketplaceProvider(
          quoteRequests: [
            band(
              'declined',
              'REJECTED',
              rejectedAt: now.subtract(const Duration(days: 1)),
            ),
          ],
        ),
      );

      expect(find.text('اعتذر'), findsOneWidget);
      expect(find.text('اعتذروا عن طلبك أمس.'), findsOneWidget);
      expect(find.text('اعرض البدائل'), findsOneWidget);
      expect(find.text('اطلب يومًا آخر'), findsOneWidget);
      // Dropped: nothing behind «ذكّره» or «فاضيين يومك».
      expect(find.text('ذكّره'), findsNothing);

      await tester.tap(find.text('اعرض البدائل'));
      await tester.pumpAndSettle();
      final tabs = tester.widget<JourneyTabSwitch>(
        find.byKey(const ValueKey('providers-tabs')),
      );
      // 2026-11-26: «استكشف» is «الدليل» (REFINEMENT_SPEC 2.8 glossary).
      expect(tabs.labels[tabs.selected], 'الدليل');
    });

    testWidgets('a request opened a day ago without a reply is named', (
      tester,
    ) async {
      final now = appNow();
      await _pump(
        tester,
        _FakeMarketplaceProvider(
          quoteRequests: [
            band(
              'seen',
              'VIEWED',
              provider: 'مقوّت الروضة',
              updatedAt: now.subtract(const Duration(days: 2)),
            ),
          ],
        ),
      );

      expect(find.text('رآه ولم يردّ'), findsOneWidget);
      expect(find.text('فتح طلبك قبل يومين، ولم يردّ بعد.'), findsOneWidget);
      expect(find.text('اطلب من غيره'), findsOneWidget);
    });

    testWidgets('a decline stays quiet while another request is going', (
      tester,
    ) async {
      await _pump(
        tester,
        _FakeMarketplaceProvider(
          quoteRequests: [
            band('declined', 'REJECTED'),
            band('other', 'SENT', provider: 'فرقة الأفراح'),
          ],
        ),
      );

      expect(find.text('اعتذر'), findsNothing);
    });

    testWidgets('a withdrawn offer names what is gone and the other offer '
        '(B-03)', (tester) async {
      final now = appNow();
      await _pump(
        tester,
        _FakeMarketplaceProvider(
          quoteRequests: [
            band(
              'lens',
              'VIEWED',
              provider: 'عدسة سبأ',
              lifecycle: 'PENDING_PROVIDER',
              offers: [
                QuoteOffer(
                  id: 'offer-lens',
                  status: 'WITHDRAWN',
                  amount: '480000',
                  currency: 'YER',
                  withdrawnAt: now.subtract(const Duration(hours: 3)),
                ),
              ],
            ),
            band(
              'studio',
              'RESPONDED',
              provider: 'ضوء صنعاء',
              lifecycle: 'RECEIVED',
              offers: [
                QuoteOffer(
                  id: 'offer-studio',
                  status: 'PENDING',
                  amount: '550000',
                  currency: 'YER',
                  validUntil: now.add(const Duration(days: 6)),
                ),
              ],
            ),
          ],
        ),
      );

      expect(find.text('سحب عرضه'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              stripMoneyDirectionalityMarks(widget.data ?? '') ==
                  'عرض 480,000 ر.ي لم يعد متاحًا. ما زال عندك عرض ضوء صنعاء 550,000 ر.ي.',
        ),
        findsOneWidget,
      );
      expect(find.text('افتح العرض الآخر'), findsOneWidget);
      expect(find.text('اسألهم لماذا'), findsOneWidget);
      // A withdrawn request is not «رآه ولم يردّ».
      expect(find.text('رآه ولم يردّ'), findsNothing);
    });

    testWidgets('a request unanswered for seven days ends with «اطلب من '
        'غيره» (B-04)', (tester) async {
      await _pump(
        tester,
        openRequests: true,
        _FakeMarketplaceProvider(
          quoteRequests: [band('hall', 'EXPIRED', provider: 'قاعة سبأ')],
        ),
      );

      expect(find.text('انتهى بلا رد'), findsOneWidget);
      expect(find.text('لم يردّوا خلال 7 أيام، وانتهى الطلب.'), findsOneWidget);
      expect(find.text('اطلب من غيره'), findsOneWidget);
    });
  });

  testWidgets('D87: an old copy of the requests says so, view only', (
    tester,
  ) async {
    final state = _FakeMarketplaceProvider(
      quoteRequests: [
        QuoteRequest.fromJson({
          'id': 'quote-stale',
          'providerId': 'provider-1',
          'weddingPlanId': 'plan-1',
          'status': 'SENT',
          'lifecycleStatus': 'SENT',
          'provider': {'id': 'provider-1', 'businessName': 'فرقة الأفراح'},
        }),
      ],
      quoteRequestsStale: true,
    );
    await _pump(tester, state);

    expect(
      find.byKey(const ValueKey('journey-list-notice-offline')),
      findsOneWidget,
    );
    expect(find.text('آخر نسخة محفوظة · للاطلاع فقط'), findsOneWidget);
  });

  testWidgets('y09 a booking confirmed since the last look opens its moment', (
    tester,
  ) async {
    QuoteRequest band(String status) => QuoteRequest.fromJson({
      'id': 'quote-band',
      'providerId': 'provider-1',
      'weddingPlanId': 'plan-1',
      'status': 'ACCEPTED',
      'lifecycleStatus': 'ACCEPTED',
      'provider': {'id': 'provider-1', 'businessName': 'فرقة الأفراح'},
      'booking': {
        'id': 'booking-band',
        'quoteRequestId': 'quote-band',
        'providerId': 'provider-1',
        'eventDate': '2027-01-21',
        'status': status,
      },
    });
    final state = _FakeMarketplaceProvider(quoteRequests: [band('REQUESTED')]);
    await _pump(tester, state);
    expect(find.textContaining('moment'), findsNothing);

    state.replaceQuotes([band('CONFIRMED')]);
    await tester.pumpAndSettle();

    expect(
      find.text('moment /wedding-plans/plan-1/providers/booked/quote-band'),
      findsOneWidget,
    );
  });

  testWidgets('y09 bookings confirmed before the first look stay quiet', (
    tester,
  ) async {
    final state = _FakeMarketplaceProvider(
      quoteRequests: [
        QuoteRequest.fromJson({
          'id': 'quote-old',
          'providerId': 'provider-1',
          'weddingPlanId': 'plan-1',
          'status': 'ACCEPTED',
          'lifecycleStatus': 'ACCEPTED',
          'booking': {
            'id': 'booking-old',
            'quoteRequestId': 'quote-old',
            'providerId': 'provider-1',
            'eventDate': '2027-01-21',
            'status': 'CONFIRMED',
          },
        }),
      ],
    );
    await _pump(tester, state);

    expect(find.textContaining('moment'), findsNothing);
  });

  testWidgets('w34 the status line opens the bookings once one exists', (
    tester,
  ) async {
    final booked = QuoteRequest.fromJson({
      'id': 'quote-booked',
      'providerId': 'provider-1',
      'weddingPlanId': 'plan-1',
      'status': 'ACCEPTED',
      'lifecycleStatus': 'ACCEPTED',
      'provider': {'id': 'provider-1', 'businessName': 'قاعة الثريا'},
      'booking': {
        'id': 'booking-1',
        'quoteRequestId': 'quote-booked',
        'providerId': 'provider-1',
        'eventDate': '2027-01-21',
        'status': 'REQUESTED',
      },
    });
    await _pump(tester, _FakeMarketplaceProvider(quoteRequests: [booked]));

    await tester.tap(find.bySemanticsLabel('الحجوزات'));
    await tester.pumpAndSettle();

    expect(
      find.text('bookings /wedding-plans/plan-1/providers/bookings'),
      findsOneWidget,
    );
  });

  testWidgets('a notification about a request opens its service page', (
    tester,
  ) async {
    final state = _FakeMarketplaceProvider(quoteOnDirectLoad: _receivedQuote());

    await _pump(tester, state, initialQuoteId: 'quote-1');

    expect(state.directlyLoadedQuoteIds, ['quote-1']);
    expect(
      find.text(
        'requests /wedding-plans/plan-1/providers/requests?quote=quote-1',
      ),
      findsOneWidget,
    );
  });

  testWidgets('offers loading failure is visible instead of hiding silently', (
    tester,
  ) async {
    final state = _FakeMarketplaceProvider(
      quoteRequestsError: aarastBackendConnectionErrorMessage,
    );

    await _pump(tester, openRequests: true, state);

    expect(find.byType(JourneyListNotice), findsOneWidget);
  });

  testWidgets('x22 a plan that asked no one starts with the hall', (
    tester,
  ) async {
    final state = _FakeMarketplaceProvider();
    final finance = _LoadedFinance(
      items: const [
        BudgetCategory(
          id: 'item-hall',
          weddingPlanId: 'plan-1',
          name: 'القاعة',
          allocatedAmount: '1500000',
        ),
      ],
    );

    await _pump(tester, openRequests: true, state, finance: finance);

    // 2026-11-26: the header's status in MSA.
    expect(find.text('لم تطلب من أحد بعد'), findsOneWidget);
    expect(find.text('نبدأ بالقاعة'), findsOneWidget);
    // The wedding's day and guests, read alike by the owner and a helper.
    expect(
      find.text(
        'لأنها تحدد يوم العرس وعدد الضيوف،\nوالقاعات تُحجز قبل العرس بشهرين.',
      ),
      findsOneWidget,
    );
    expect(find.text('قاعات لعرسك'), findsOneWidget);
    expect(find.text('ضمن بندك في صنعاء'), findsOneWidget);
    expect(find.text('حجزت خارج اعّرست'), findsOneWidget);
    // 2026-11-26: «استكشف» is «الدليل».
    expect(find.text('تصفّح الدليل'), findsOneWidget);
    // Nothing knows which halls are free on a day, and an empty board or
    // the tabs would say "nothing yet" a second time.
    expect(find.textContaining('فاضية'), findsNothing);
    expect(find.byKey(const ValueKey('providers-tabs')), findsNothing);
    expect(find.byKey(const ValueKey('providers-search')), findsNothing);
    expect(find.text('خدمات عرسك'), findsNothing);

    await tester.tap(find.text('قاعات لعرسك'));
    await tester.pumpAndSettle();
    expect(state.budgetIntents.single.budgetCategoryName, 'القاعة');
    expect(state.budgetIntents.single.allocatedAmount, '1500000');
    expect(state.budgetIntents.single.providerCategoryIds, ['cat-halls']);
    expect(find.byKey(const ValueKey('providers-tabs')), findsOneWidget);
  });

  // NEW-968 (the walk of every role, 2026-12-05): the groom's brother, who
  // works on the providers of محمد's plan, read the owner's words there:
  // «قاعات لعرسك», «ضمن بندك» of an item whose money he may not see, and
  // «أين عرسك؟» that sends him to a place he cannot set.
  testWidgets('NEW-968 a participant reads the providers tab as the plan\'s, '
      'and the item\'s verdict only with the money right', (tester) async {
    for (final seesMoney in [false, true]) {
      final state = _FakeMarketplaceProvider();
      final finance = _LoadedFinance(
        items: const [
          BudgetCategory(
            id: 'item-hall',
            weddingPlanId: 'plan-1',
            name: 'القاعة',
            allocatedAmount: '1500000',
          ),
        ],
        seesMoney: seesMoney,
      );

      await _pump(
        tester,
        openRequests: true,
        state,
        finance: finance,
        profile: _participant,
        selected: _helperPath(seesMoney: seesMoney),
        planBookings: const [],
      );

      expect(find.text('نبدأ بالقاعة'), findsOneWidget, reason: '$seesMoney');
      expect(find.text('قاعات للعرس'), findsOneWidget, reason: '$seesMoney');
      expect(
        find.text(seesMoney ? 'ضمن بند العرس في صنعاء' : 'في صنعاء'),
        findsOneWidget,
        reason: '$seesMoney',
      );
      expect(find.textContaining('عرسك'), findsNothing, reason: '$seesMoney');
      expect(find.textContaining('بندك'), findsNothing, reason: '$seesMoney');

      // The plan's place is incomplete; it is the owner's to set.
      await tester.tap(find.text('تصفّح الدليل'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('marketplace-location-prompt')),
        findsNothing,
        reason: '$seesMoney',
      );
      expect(find.textContaining('عرسك'), findsNothing, reason: '$seesMoney');
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  // NEW-968: محمد booked the hall for the wedding; his brother, helping with
  // the providers, read it «محجوز يوم العرس» in the danger's colour, as a
  // day someone else took: his requests are his own, and the booking is
  // not among them. The plan's confirmed bookings, whoever asked, hold the
  // day for the plan.
  testWidgets('NEW-968 a participant\'s directory knows the plan\'s own '
      'bookings', (tester) async {
    final state = _FakeMarketplaceProvider();
    await _pump(
      tester,
      state,
      profile: _participant,
      selected: _helperPath(seesMoney: false),
      planBookings: const [],
      planBookingDays: const [
        {
          'id': 'booking-hall',
          'providerId': 'hall-1',
          'eventDate': '2027-01-21',
          'status': 'CONFIRMED',
          'lifecycleStatus': 'CONFIRMED',
          'canAct': false,
        },
        {
          'id': 'booking-asked',
          'providerId': 'photo-1',
          'eventDate': '2027-01-21',
          'status': 'REQUESTED',
          'lifecycleStatus': 'REQUESTED',
          'canAct': false,
        },
      ],
    );

    // Only a confirmed booking holds the day.
    expect(state.planHeld, {
      'plan-1': ['hall-1'],
    });
  });

  testWidgets('NEW-968 who sets the plan\'s details is asked for the '
      'wedding\'s place, in his voice', (tester) async {
    Future<void> openDirectory() async {
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('providers-tabs')),
          matching: find.text('الدليل'),
        ),
      );
      await tester.pumpAndSettle();
    }

    await _pump(tester, _FakeMarketplaceProvider());
    await openDirectory();
    expect(find.text('أين عرسك؟'), findsOneWidget);
    expect(find.text('أكمل مكان العرس لنعرض مزوّدي مدينتك.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());

    await _pump(
      tester,
      _FakeMarketplaceProvider(),
      profile: _participant,
      selected: _helperPath(seesMoney: false, editsPlan: true),
      planBookings: const [],
    );
    await openDirectory();
    expect(find.text('أين العرس؟'), findsOneWidget);
    expect(
      find.text('أكمل مكان العرس لنعرض مزوّدي مدينة العرس.'),
      findsOneWidget,
    );
  });

  // RA-MO-19: a plan without an account opens «طلباتي» on x22 at once, and
  // x22 read money that nothing had loaded there: «حجزت برا اعّرست» (it
  // needs the money rights) and «على قد بندك» were left out without a word.
  testWidgets('x22 without an account reads the plan money first', (
    tester,
  ) async {
    final finance = _UnreadFinance(
      planId: _phonePlanId,
      items: const [
        BudgetCategory(
          id: 'item-hall',
          weddingPlanId: _phonePlanId,
          name: 'القاعة',
          allocatedAmount: '1500000',
        ),
      ],
    );

    await _pump(
      tester,
      openRequests: true,
      _FakeMarketplaceProvider(),
      finance: finance,
      account: false,
    );

    expect(finance.loads, [_phonePlanId]);
    expect(find.text('نبدأ بالقاعة'), findsOneWidget);
    expect(find.text('حجزت خارج اعّرست'), findsOneWidget);
    expect(find.textContaining('ضمن بندك'), findsOneWidget);
  });

  testWidgets('x22 «حجزت برا اعّرست» opens the agreement on someone outside', (
    tester,
  ) async {
    await _pump(
      tester,
      openRequests: true,
      _FakeMarketplaceProvider(),
      finance: _LoadedFinance(),
    );

    await tester.tap(find.text('حجزت خارج اعّرست'));
    await tester.pumpAndSettle();
    expect(find.text('cost outside true'), findsOneWidget);
  });

  testWidgets('x22 «استكشف كل الخدمات» gives way to the tabs', (tester) async {
    await _pump(
      tester,
      openRequests: true,
      _FakeMarketplaceProvider(),
      finance: _LoadedFinance(),
    );

    await tester.tap(find.text('تصفّح الدليل'));
    await tester.pumpAndSettle();

    expect(find.text('نبدأ بالقاعة'), findsNothing);
    expect(find.byKey(const ValueKey('providers-tabs')), findsOneWidget);
    // Changed on purpose (Rashad 2026-11-18): «استكشف» opens on its search
    // box, not a magnifier in the header.
    expect(find.byKey(const Key('marketplace-search-field')), findsOneWidget);
  });

  testWidgets('x22 is gone once something is booked outside', (tester) async {
    final finance = _LoadedFinance(
      items: const [
        BudgetCategory(
          id: 'item-hall',
          weddingPlanId: 'plan-1',
          name: 'القاعة',
        ),
      ],
      agreements: const [
        WeddingCost(
          id: 'cost-1',
          weddingPlanId: 'plan-1',
          budgetCategoryId: 'item-hall',
          title: 'القاعة',
          totalAmount: '1500000',
          paidAmount: '0',
          remainingAmount: '1500000',
          status: 'ACTIVE',
          partyName: 'قاعة سبأ',
        ),
      ],
    );

    await _pump(
      tester,
      openRequests: true,
      _FakeMarketplaceProvider(),
      finance: finance,
    );

    expect(find.text('نبدأ بالقاعة'), findsNothing);
    expect(find.text('قاعة سبأ · خارج اعّرست'), findsOneWidget);
  });

  testWidgets('the mahr agreed with the bride\'s family is no service row', (
    tester,
  ) async {
    final finance = _LoadedFinance(
      items: const [
        BudgetCategory(
          id: 'item-hall',
          weddingPlanId: 'plan-1',
          name: 'القاعة',
        ),
        BudgetCategory(
          id: 'item-mahr',
          weddingPlanId: 'plan-1',
          name: 'المهر',
          isMahr: true,
        ),
      ],
      agreements: const [
        WeddingCost(
          id: 'cost-mahr',
          weddingPlanId: 'plan-1',
          budgetCategoryId: 'item-mahr',
          title: 'المهر',
          totalAmount: '1000000',
          paidAmount: '0',
          remainingAmount: '1000000',
          status: 'ACTIVE',
          partyName: 'أهل العروسة',
        ),
      ],
    );

    await _pump(tester, _FakeMarketplaceProvider(), finance: finance);

    expect(find.text('أهل العروسة · خارج اعّرست'), findsNothing);
    expect(find.text('المهر'), findsNothing);
  });

  testWidgets('f09 cards grow with large text at 320px', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 900);
    tester.platformDispatcher.textScaleFactorTestValue = appTextScaler(
      1.3,
    ).scale(1);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    FavoriteProvider saved(String id) => FavoriteProvider(
      id: 'fav-$id',
      providerId: id,
      provider: MarketplaceProvider(
        id: id,
        businessName: 'قاعة السعادة للأفراح والمناسبات $id',
        ownerName: 'مالك',
        ratingAverage: 0,
        ratingCount: 0,
        primaryCategory: const ProviderCategory(
          id: 'cat-hall',
          nameAr: 'الصالات والقاعات',
        ),
      ),
    );
    await _pump(
      tester,
      _FakeMarketplaceProvider(
        favorites: [saved('p1'), saved('p2'), saved('p3')],
      ),
      finance: _LoadedFinance(),
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('providers-tabs')),
        matching: find.text('المفضلة'),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('providers-favorite-p3')), findsOneWidget);
  });

  testWidgets('D72: «استكشف» comes first and opens when nothing is under way', (
    tester,
  ) async {
    await _pump(tester, _FakeMarketplaceProvider());

    final tabs = tester.widget<JourneyTabSwitch>(
      find.byKey(const ValueKey('providers-tabs')),
    );
    // 2026-11-26: «استكشف» is «الدليل» (REFINEMENT_SPEC 2.8 glossary).
    expect(tabs.labels, ['الدليل', 'طلباتي', 'المحادثات', 'المفضلة']);
    expect(tabs.labels[tabs.selected], 'الدليل');
  });

  // RA-MO-256 (batch 7): a plan on the phone, without an account, showed
  // «المحادثات» and «المفضلة», both kept in an account: dead ends.
  testWidgets('a guest\'s plan on the phone has the two tabs that work', (
    tester,
  ) async {
    await _pump(tester, _FakeMarketplaceProvider(), account: false);

    final tabs = tester.widget<JourneyTabSwitch>(
      find.byKey(const ValueKey('providers-tabs')),
    );
    expect(tabs.labels, ['الدليل', 'طلباتي']);
  });

  testWidgets('D72: a request under way opens on «طلباتي»', (tester) async {
    await _pump(
      tester,
      _FakeMarketplaceProvider(quoteRequests: [_waitingQuote('quote-waiting')]),
    );

    final tabs = tester.widget<JourneyTabSwitch>(
      find.byKey(const ValueKey('providers-tabs')),
    );
    expect(tabs.labels[tabs.selected], 'طلباتي');
  });

  testWidgets('a plan that could not be read keeps its own tabs', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeMarketplaceProvider(quoteRequests: [_waitingQuote('quote-waiting')]),
      planReadFails: true,
    );

    final tabs = find.byKey(const ValueKey('providers-tabs'));
    expect(tabs, findsOneWidget);
    for (final tab in ['طلباتي', 'المحادثات', 'المفضلة']) {
      expect(
        find.descendant(of: tabs, matching: find.text(tab)),
        findsOneWidget,
      );
    }
  });

  testWidgets('saved hearts that could not be read are not «nothing saved»', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeMarketplaceProvider(
        quoteRequests: [_waitingQuote('quote-waiting')],
        favoritesError: 'ما وصلنا للخادم',
      ),
      finance: _LoadedFinance(),
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('providers-tabs')),
        matching: find.text('المفضلة'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('providers-favorites-empty')),
      findsNothing,
    );
    // 2026-11-26: the favourites' own error state, in MSA.
    expect(find.text('أعد المحاولة'), findsWidgets);
  });

  testWidgets('f09 picks two saved providers and compares them', (
    tester,
  ) async {
    FavoriteProvider saved(String id, String name) => FavoriteProvider(
      id: 'fav-$id',
      providerId: id,
      provider: MarketplaceProvider(
        id: id,
        businessName: name,
        ownerName: 'مالك',
        ratingAverage: 0,
        ratingCount: 0,
        primaryCategory: const ProviderCategory(
          id: 'cat-photo',
          nameAr: 'تصوير',
        ),
      ),
    );
    MarketplaceService priced(String id, String price) => MarketplaceService(
      id: 'service-$id',
      providerId: id,
      title: 'باقة',
      isActive: true,
      basePrice: price,
      currency: 'YER',
    );
    final marketplace = _FakeMarketplaceProvider(
      favorites: [
        saved('p1', 'فرقة الأفراح'),
        saved('p2', 'الفنان أيمن القاضي'),
        saved('p3', 'ضوء صنعاء'),
      ],
      // The saved list carries no prices: p1's page was read with a price,
      // p2's with none, and p3's not yet.
      pages: {
        'p1': [priced('p1', '350000'), priced('p1', '450000')],
        'p2': const [],
      },
    );
    await _pump(tester, marketplace, finance: _LoadedFinance());
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('providers-tabs')),
        matching: find.text('المفضلة'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('فرقة الأفراح'), findsOneWidget);
    expect(find.text('ضوء صنعاء'), findsOneWidget);
    expect(find.text('من 350,000\u{00a0}ر.ي'), findsOneWidget);
    expect(find.textContaining('ألف'), findsNothing);
    // Changed on purpose (2026-11-26, one row anatomy): a saved row says
    // its price as every row does, whole (D173: «من 350,000 ر.ي», it was
    // «من 350 ألفًا»), or «السعر عند الطلب» only where nothing is priced,
    // never while unknown.
    expect(find.text('السعر عند الطلب'), findsOneWidget);
    expect(marketplace.pageLoads, ['p3']);
    // «قارن الاثنين» compared profiles under the offers' name (C47).
    expect(find.text('قارن الاثنين'), findsNothing);

    // A third pick lets go of the first one picked.
    await tester.tap(find.byKey(const ValueKey('providers-favorite-pick-p3')));
    await tester.pump();
    // Changed on purpose (UX critique): «قارن بينهم», not «الملفين».
    // 2026-11-26: «قارن بين الاثنين» (two are compared, in MSA).
    await tester.tap(find.text('قارن بين الاثنين'));
    await tester.pumpAndSettle();

    expect(find.text('compare p2,p3'), findsOneWidget);
  });

  // UX critique (favorites_compare.png): a band was set beside a
  // photographer. Only the same service compares.
  testWidgets('f09 compares only providers of the same service', (
    tester,
  ) async {
    FavoriteProvider saved(String id, String name, String kind) =>
        FavoriteProvider(
          id: 'fav-$id',
          providerId: id,
          provider: MarketplaceProvider(
            id: id,
            businessName: name,
            ownerName: 'مالك',
            ratingAverage: 0,
            ratingCount: 0,
            primaryCategory: ProviderCategory(id: kind, nameAr: kind),
          ),
        );
    final marketplace = _FakeMarketplaceProvider(
      favorites: [
        saved('band', 'فرقة الأفراح', 'cat-band'),
        saved('p1', 'ضوء صنعاء', 'cat-photo'),
        saved('p2', 'عدسة سبأ', 'cat-photo'),
      ],
      pages: {'band': const [], 'p1': const [], 'p2': const []},
    );
    await _pump(tester, marketplace, finance: _LoadedFinance());
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('providers-tabs')),
        matching: find.text('المفضلة'),
      ),
    );
    await tester.pumpAndSettle();

    // The first two of the same service start picked, not the first two.
    expect(
      find.byKey(const ValueKey('providers-favorites-same-kind')),
      findsNothing,
    );
    // 2026-11-26: «قارن بين الاثنين» (two are compared, in MSA).
    await tester.tap(find.text('قارن بين الاثنين'));
    await tester.pumpAndSettle();
    expect(find.text('compare p1,p2'), findsOneWidget);
  });

  testWidgets('f09 picking another service starts a new pair', (tester) async {
    FavoriteProvider saved(String id, String name, String kind) =>
        FavoriteProvider(
          id: 'fav-$id',
          providerId: id,
          provider: MarketplaceProvider(
            id: id,
            businessName: name,
            ownerName: 'مالك',
            ratingAverage: 0,
            ratingCount: 0,
            primaryCategory: ProviderCategory(id: kind, nameAr: kind),
          ),
        );
    final marketplace = _FakeMarketplaceProvider(
      favorites: [
        saved('p1', 'ضوء صنعاء', 'cat-photo'),
        saved('p2', 'عدسة سبأ', 'cat-photo'),
        saved('band', 'فرقة الأفراح', 'cat-band'),
      ],
      pages: {'band': const [], 'p1': const [], 'p2': const []},
    );
    await _pump(tester, marketplace, finance: _LoadedFinance());
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('providers-tabs')),
        matching: find.text('المفضلة'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('providers-favorite-pick-band')),
    );
    await tester.pump();
    // The band alone is picked: nothing to set beside it, and it says why.
    expect(
      find.byKey(const ValueKey('providers-favorites-same-kind')),
      findsOneWidget,
    );
    final compare = tester.widget<JourneyButton>(
      find.byKey(const ValueKey('providers-favorites-compare')),
    );
    expect(compare.onPressed, isNull);
  });

  testWidgets('x22 is gone once a provider is saved', (tester) async {
    await _pump(
      tester,
      _FakeMarketplaceProvider(
        favorites: const [FavoriteProvider(id: 'fav-1', providerId: 'p-1')],
      ),
      finance: _LoadedFinance(),
    );

    expect(find.text('نبدأ بالقاعة'), findsNothing);
    expect(find.byKey(const ValueKey('providers-tabs')), findsOneWidget);
  });

  testWidgets('x22 waits for the money items instead of flashing', (
    tester,
  ) async {
    await _pump(
      tester,
      openRequests: true,
      _FakeMarketplaceProvider(),
      finance: _LoadedFinance(loading: true),
    );

    expect(find.text('نبدأ بالقاعة'), findsNothing);
    expect(find.text('خدمات عرسك'), findsNothing);
    expect(find.byKey(const ValueKey('providers-tabs')), findsNothing);
  });

  testWidgets('x22 stays readable at 320px and 1.3 text', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 900);
    tester.platformDispatcher.textScaleFactorTestValue = appTextScaler(
      1.3,
    ).scale(1);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });

    await _pump(
      tester,
      openRequests: true,
      _FakeMarketplaceProvider(),
      finance: _LoadedFinance(),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('نبدأ بالقاعة'), findsOneWidget);
  });

  testWidgets('the board stays readable at 320px and 1.3 text', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 900);
    tester.platformDispatcher.textScaleFactorTestValue = appTextScaler(
      1.3,
    ).scale(1);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    final state = _FakeMarketplaceProvider(
      quoteRequests: [_receivedQuote(), _waitingQuote('quote-waiting')],
    );

    await _pump(tester, state);

    expect(tester.takeException(), isNull);
    expect(find.text('خدمات عرسك'), findsOneWidget);
  });

  // RA-MO-361: the compare box on a saved provider's card was hidden in the
  // card's one label; a screen reader could open the provider, never pick.
  testWidgets('a screen reader picks a saved provider to compare', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    FavoriteProvider saved(String id, String name) => FavoriteProvider(
      id: 'fav-$id',
      providerId: id,
      provider: MarketplaceProvider(
        id: id,
        businessName: name,
        ownerName: 'مالك',
        ratingAverage: 0,
        ratingCount: 0,
        primaryCategory: const ProviderCategory(
          id: 'cat-photo',
          nameAr: 'تصوير',
        ),
      ),
    );
    final marketplace = _FakeMarketplaceProvider(
      favorites: [
        saved('p1', 'فرقة الأفراح'),
        saved('p2', 'الفنان أيمن القاضي'),
        saved('p3', 'ضوء صنعاء'),
      ],
    );
    await _pump(tester, marketplace, finance: _LoadedFinance());
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('providers-tabs')),
        matching: find.text('المفضلة'),
      ),
    );
    await tester.pumpAndSettle();
    expectEveryButtonActs();

    await pressSpoken(
      tester,
      find.byKey(const ValueKey('providers-favorite-pick-p3')),
      label: 'اختيار للمقارنة',
    );
    // 2026-11-26: «قارن بين الاثنين» (two are compared, in MSA).
    await tester.tap(find.text('قارن بين الاثنين'));
    await tester.pumpAndSettle();
    expect(find.text('compare p2,p3'), findsOneWidget);
    semantics.dispose();
  });
}

Future<GoRouter> _pump(
  WidgetTester tester,
  _FakeMarketplaceProvider state, {
  String? initialQuoteId,
  // With nothing under way the tab opens on «استكشف» (D72); these cases
  // read «طلباتي», so they open it as the owner would.
  bool openRequests = false,
  FinanceProvider? finance,
  bool planReadFails = false,
  // A plan kept on the phone: no session, so no account (RA-MO-19).
  bool account = true,
  // Who reads, as the app root sets it above the routes, and the path they
  // opened (the owner's unless said).
  JourneyProfile profile = JourneyProfile.groom,
  AccountContext? selected,
  // The plan's bookings as a participant reads them (D52), when given.
  List<Map<String, dynamic>>? planBookings,
  // The plan's open requests and confirmed bookings, whoever asked
  // (RA-MO-338), as the server answers them; none when not given.
  List<Map<String, dynamic>> planBookingDays = const [],
}) async {
  final router = GoRouter(
    initialLocation: '/providers',
    routes: [
      GoRoute(
        path: appRoute('/providers'),
        builder: (context, state) => ProviderMarketplaceScreen(
          weddingPlanId: 'plan-1',
          initialQuoteId: initialQuoteId,
        ),
      ),
      GoRoute(
        path: appRoute('/wedding-plans/:id/providers/requests'),
        builder: (context, state) => Text('requests ${state.uri}'),
      ),
      GoRoute(
        path: appRoute('/wedding-plans/:id/money/costs/create'),
        builder: (context, state) => Text(
          'cost outside ${(state.extra as CostDraftIntent?)?.outsideParty}',
        ),
      ),
      GoRoute(
        path: appRoute('/wedding-plans/:id/providers/booked/:quoteId'),
        builder: (context, state) => Text('moment ${state.uri}'),
      ),
      GoRoute(
        path: appRoute('/wedding-plans/:id/providers/bookings'),
        builder: (context, state) => Text('bookings ${state.uri}'),
      ),
      GoRoute(
        path: appRoute('/providers/favorites'),
        builder: (context, state) =>
            Text('compare ${state.uri.queryParameters['compare']}'),
      ),
    ],
  );
  addTearDown(router.dispose);
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final authStorage = AuthStorage(preferences);
  // Without an account the plan is the one kept on the phone, with its place.
  final guestStorage = GuestOnboardingStorage(preferences);
  if (!account) {
    await guestStorage.saveDraft(
      GuestOnboardingDraft(
        guestPlanId: _phonePlanId,
        planName: 'خطة على الجوال',
        createdAt: DateTime.utc(2026, 10, 1),
        isGuestPlan: true,
        needsSync: true,
        selectedPath: GuestOnboardingPath.weddingUser,
        persona: GuestPersona.groom,
        governorate: 'صنعاء',
        city: 'صنعاء',
        district: 'السبعين',
        neighborhood: 'حدة',
        street: null,
        addressNote: null,
        weddingDate: DateTime(2027, 1, 21),
        weddingDateUnknown: false,
        priorities: const ['budget'],
        currency: 'YER',
        estimatedBudget: '1000000',
        selectedCategoryKeys: const ['hall'],
      ),
    );
  }
  if (account) {
    await authStorage.saveSession(
      accessToken: 'test-token',
      user: const SafeUser(
        id: 'user-1',
        name: 'رشاد',
        role: 'CUSTOMER',
        status: 'ACTIVE',
      ),
    );
  }
  final apiClient = ApiClient(tokenProvider: authStorage.readAccessToken);
  final authRepository = AuthRepository(apiClient, authStorage);
  final authController = _AuthedController(authRepository)..restoreSession();
  final selectedAccountContext =
      selected ??
      accountContext(role: AccountContextRole.owner, planId: 'plan-1');
  final accountContextController = AccountContextController(
    contextsApi: _StaticContextsGateway(selectedAccountContext),
    authStorage: authStorage,
    setActiveWeddingPlan: (_) async {},
  );
  await accountContextController.refresh(allowInitialSingleContext: true);
  final weddingPlans = _SelectedWeddingPlansProvider(
    WeddingPlan(
      id: 'plan-1',
      ownerUserId: 'user-1',
      title: 'خطة الاختبار',
      city: 'صنعاء',
      currency: 'YER',
      status: 'PLANNING',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    ),
    readFails: planReadFails,
  );
  addTearDown(accountContextController.dispose);
  addTearDown(weddingPlans.dispose);

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AuthStorage>.value(value: authStorage),
        Provider<GuestOnboardingStorage>.value(value: guestStorage),
        Provider<AuthRepository>.value(value: authRepository),
        ChangeNotifierProvider<AuthController>.value(value: authController),
        ChangeNotifierProvider<AccountContextController>.value(
          value: accountContextController,
        ),
        ChangeNotifierProvider<WeddingPlansProvider>.value(value: weddingPlans),
        ChangeNotifierProvider<ProviderMarketplaceProvider>.value(value: state),
        if (finance != null)
          ChangeNotifierProvider<FinanceProvider>.value(value: finance),
        Provider<ApiClient>.value(value: _planBookingsClient(planBookingDays)),
        if (planBookings != null)
          ChangeNotifierProvider<PlanReadViewProvider>(
            create: (_) =>
                PlanReadViewProvider(weddingPlansApi: _PlanView(planBookings)),
          ),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
        builder: (context, child) =>
            JourneyProfileScope(profile: profile, child: child!),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (openRequests) {
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('providers-tabs')),
        matching: find.text('طلباتي'),
      ),
    );
    await tester.pumpAndSettle();
  }
  return router;
}

class _SelectedWeddingPlansProvider extends WeddingPlansProvider {
  _SelectedWeddingPlansProvider(this.plan, {this.readFails = false})
    : super(
        WeddingPlansApi(ApiClient(tokenProvider: () async => 'test-token')),
      );

  final WeddingPlan plan;

  /// A weak network: the plan is never read.
  final bool readFails;

  @override
  WeddingPlan? get selectedPlan => readFails ? null : plan;

  @override
  Future<void> loadWeddingPlan(String id) async {}
}

class _StaticContextsGateway implements AccountContextsGateway {
  const _StaticContextsGateway(this.context);

  final AccountContext context;

  @override
  Future<List<AccountContext>> listContexts() async => [context];

  @override
  Future<AccountContext> validateContext(String contextKey) async => context;
}

/// A client that answers the plan's bookings (RA-MO-338) with [days] and
/// refuses everything else.
ApiClient _planBookingsClient(List<Map<String, dynamic>> days) {
  final client = ApiClient(tokenProvider: () async => 'test-token');
  client.dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) =>
          options.path.endsWith('/api/v1/me/wedding-plans/plan-1/bookings')
          ? handler.resolve(
              Response(requestOptions: options, statusCode: 200, data: days),
            )
          : handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.connectionError,
              ),
            ),
    ),
  );
  return client;
}

/// The plan's read view (D52) with these bookings.
class _PlanView extends WeddingPlansApi {
  _PlanView(this.bookings)
    : super(ApiClient(tokenProvider: () async => 'test-token'));

  final List<Map<String, dynamic>> bookings;

  @override
  Future<PlanReadView> getPlanReadView(String planId) async =>
      PlanReadView.fromJson({
        'weddingPlanId': planId,
        'tasks': {'total': 0, 'done': 0, 'items': const []},
        'guests': {
          'total': 0,
          'confirmed': 0,
          'pending': 0,
          'declined': 0,
          'items': const [],
        },
        'bookings': {'items': bookings},
      });
}

/// The plan's money, already loaded.
class _LoadedFinance extends FinanceProvider {
  _LoadedFinance({
    this.items = const [],
    this.agreements = const [],
    this.loading = false,
    this.seesMoney,
  }) : super(FinanceApi(ApiClient(tokenProvider: () async => 'test-token')));

  final List<BudgetCategory> items;
  final List<WeddingCost> agreements;
  final bool loading;

  /// The reader's right to the plan's money: the owner's (both) unless the
  /// case says a participant's.
  final bool? seesMoney;

  @override
  bool get canViewMoney => seesMoney ?? true;

  @override
  String? get loadedPlanId => 'plan-1';

  @override
  bool get isLoading => loading;

  @override
  bool get canManageMoney => seesMoney ?? true;

  @override
  List<BudgetCategory> get categories => items;

  // G40: as the money summary lists them, the hall item searches halls.
  @override
  List<String> providerCategoryIdsFor(String itemId) =>
      itemId == 'item-hall' ? const ['cat-halls'] : const [];

  @override
  List<WeddingCost> get costs => agreements;

  @override
  Future<void> loadMoney(
    String planId, {
    bool canViewMoney = true,
    bool canManageMoney = true,
  }) async {}
}

/// A plan kept on the phone, without an account (RA-MO-19).
const _phonePlanId = 'guest-plan-board';

/// The plan's money before anything read it: loaded only when asked.
class _UnreadFinance extends _LoadedFinance {
  _UnreadFinance({required this.planId, super.items});

  final String planId;
  final loads = <String>[];
  bool _read = false;

  @override
  String? get loadedPlanId => _read ? planId : null;

  @override
  bool get canManageMoney => _read;

  @override
  List<BudgetCategory> get categories => _read ? items : const [];

  @override
  Future<void> loadMoney(
    String planId, {
    bool canViewMoney = true,
    bool canManageMoney = true,
  }) async {
    loads.add(planId);
    _read = true;
    notifyListeners();
  }
}

class _FakeMarketplaceProvider extends ProviderMarketplaceProvider {
  _FakeMarketplaceProvider({
    List<QuoteRequest> quoteRequests = const [],
    bool quoteRequestsStale = false,
    this.quoteOnDirectLoad,
    this.quoteRequestsError,
    this.favorites = const [],
    this.favoritesError,
    this.pages = const {},
  }) : stale = quoteRequestsStale,
       quoteRequestsData = List.of(quoteRequests),
       super(MarketplaceApi(ApiClient(tokenProvider: () async => null)));

  final List<FavoriteProvider> favorites;
  final String? favoritesError;
  final bool stale;

  @override
  bool get quoteRequestsStale => stale;

  @override
  String? get favoriteProvidersErrorMessage => favoritesError;

  /// Provider pages the app has read: their services by provider id.
  final Map<String, List<MarketplaceService>> pages;
  final pageLoads = <String>[];
  final budgetIntents = <ProviderBudgetMatchIntent>[];
  final planHeld = <String, List<String>>{};

  @override
  void setPlanHeldBookings(
    String weddingPlanId,
    Iterable<({String providerId, DateTime day})> bookings,
  ) {
    planHeld[weddingPlanId] = [
      for (final booking in bookings) booking.providerId,
    ];
    super.setPlanHeldBookings(weddingPlanId, bookings);
  }

  @override
  List<FavoriteProvider> get favoriteProviders => favorites;

  @override
  MarketplaceProvider? providerDetails(String id) => pages.containsKey(id)
      ? favorites.firstWhere((item) => item.providerId == id).provider
      : null;

  @override
  List<MarketplaceService> servicesFor(String id) => pages[id] ?? const [];

  @override
  Future<void> loadProviderDetails(
    String providerId, {
    String? weddingPlanId,
  }) async {
    pageLoads.add(providerId);
  }

  @override
  Future<void> applyBudgetMatchIntent(ProviderBudgetMatchIntent intent) async {
    budgetIntents.add(intent);
  }

  final List<QuoteRequest> quoteRequestsData;

  /// The requests as a fresh load returns them.
  void replaceQuotes(List<QuoteRequest> quotes) {
    quoteRequestsData
      ..clear()
      ..addAll(quotes);
    notifyListeners();
  }

  final QuoteRequest? quoteOnDirectLoad;
  final String? quoteRequestsError;
  final acceptedQuoteIds = <String>[];
  final rejectedQuoteIds = <String>[];
  final directlyLoadedQuoteIds = <String>[];

  @override
  bool get isLoading => false;

  @override
  bool get isSubmitting => false;

  @override
  String? get errorMessage => null;

  @override
  String? get quoteRequestsErrorMessage => quoteRequestsError;

  @override
  String get search => '';

  @override
  String? get cityId => null;

  @override
  String? get categoryId => null;

  @override
  List<MarketplaceCity> get cities => const [];

  // The directory's venue kind, by the catalog's slug (G40, x22).
  @override
  List<ProviderCategory> get categories => const [
    ProviderCategory(id: 'cat-halls', nameAr: 'صالة', slug: 'wedding-halls'),
  ];

  @override
  List<MarketplaceProvider> get providers => const [];

  @override
  Set<String> get favoriteProviderIds => const {};

  @override
  List<QuoteRequest> get quoteRequests => quoteRequestsData;

  @override
  bool get includesAccountData => true;

  @override
  Future<void> loadMarketplace({
    bool? includeAccountData,
    String? weddingPlanId,
    bool updateQuoteScope = false,
  }) async {}

  @override
  Future<bool> loadQuoteRequest(
    String quoteRequestId, {
    String? expectedWeddingPlanId,
  }) async {
    directlyLoadedQuoteIds.add(quoteRequestId);
    final quote = quoteOnDirectLoad;
    if (quote == null ||
        quote.id != quoteRequestId ||
        quote.weddingPlanId != expectedWeddingPlanId) {
      return false;
    }
    quoteRequestsData
      ..removeWhere((item) => item.id == quote.id)
      ..insert(0, quote);
    notifyListeners();
    return true;
  }

  @override
  Future<void> setCity(String? id) async {}

  @override
  Future<void> setSearch(String value) async {}

  @override
  Future<bool> acceptQuote(QuoteRequest quote) async {
    acceptedQuoteIds.add(quote.id);
    return true;
  }

  @override
  Future<bool> rejectQuote(QuoteRequest quote, {String? reason}) async {
    rejectedQuoteIds.add(quote.id);
    return true;
  }
}

class _AuthedController extends AuthController {
  _AuthedController(super.authRepository);

  @override
  AuthStatus get status => AuthStatus.authenticated;
}
