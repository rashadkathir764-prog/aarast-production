import 'dart:async';

import 'package:aarast_mobile/core/experience_v3/aarast_v3.dart';
import 'package:aarast_mobile/core/media/media_upload_api.dart';
import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/storage/auth_storage.dart';
import 'package:aarast_mobile/core/theme/app_theme.dart';
import 'package:aarast_mobile/core/session/safe_user.dart';
import 'package:aarast_mobile/core/utils/app_clock.dart';
import 'package:aarast_mobile/features/chat/data/chat_api.dart';
import 'package:aarast_mobile/features/chat/data/chat_outbox.dart';
import 'package:aarast_mobile/features/chat/data/chat_realtime_client.dart';
import 'package:aarast_mobile/features/chat/models/chat_models.dart';
import 'package:aarast_mobile/features/chat/providers/chat_provider.dart';
import 'package:aarast_mobile/features/chat/screens/chat_screen.dart';
import 'package:aarast_mobile/features/chat/screens/quote_conversation_entry_screen.dart';
import 'package:aarast_mobile/features/chat/widgets/conversation_list_view.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../support/app_route_table.dart';
import '../../support/facts.dart';

void main() {
  late AuthStorage storage;

  test(
    'G38: a text written with no network waits, then goes with the same request id',
    () async {
      final preferences = await SharedPreferences.getInstance();
      final outbox = ChatOutbox(preferences);
      final api = _OfflineChatApi();
      final chat = ChatProvider(
        api: api,
        realtime: _FakeRealtimeClient(storage),
        authStorage: storage,
        outbox: outbox,
      );
      await chat.openConversation('conversation-1');

      expect(await chat.send('conversation-1', 'السلام عليكم'), isTrue);
      final waiting = chat.timelineFor('conversation-1').last.message!;
      expect(waiting.queued, isTrue);
      expect(chat.queuedMessages, hasLength(1));
      final firstId = api.sentRequestIds.single;
      expect(firstId, isNotNull);

      api.online = true;
      await chat.flushOutbox();
      expect(api.sentRequestIds.last, firstId);
      expect(chat.queuedMessages, isEmpty);
      expect(chat.timelineFor('conversation-1').last.message!.queued, isFalse);
    },
  );

  test(
    'RA-BE-81: a text the server asks to wait (429) waits, then goes with the same request id',
    () async {
      final preferences = await SharedPreferences.getInstance();
      final clock = _Clock(DateTime.utc(2026, 7, 7, 13));
      final api = _OfflineChatApi()
        ..online = true
        ..rateLimited = true;
      final chat = ChatProvider(
        api: api,
        realtime: _FakeRealtimeClient(storage),
        authStorage: storage,
        outbox: ChatOutbox(preferences),
        now: clock.call,
      );
      await chat.openConversation('conversation-1');

      expect(await chat.send('conversation-1', 'السلام عليكم'), isTrue);
      expect(chat.timelineFor('conversation-1').last.message!.queued, isTrue);
      expect(chat.queuedMessages, hasLength(1));
      // Still too many: it keeps waiting, not dropped.
      await chat.flushOutbox();
      expect(chat.queuedMessages, hasLength(1));

      api.rateLimited = false;
      // RA-MO-347: the conversation waits out its backoff first.
      clock.advance(const Duration(minutes: 2));
      await chat.flushOutbox();
      expect(chat.queuedMessages, isEmpty);
      expect(api.sentRequestIds.toSet(), hasLength(1));
    },
  );

  test(
    'RA-BE-95: a waiting text the server refuses is kept and handed back with its reason',
    () async {
      final preferences = await SharedPreferences.getInstance();
      final api = _OfflineChatApi();
      final chat = ChatProvider(
        api: api,
        realtime: _FakeRealtimeClient(storage),
        authStorage: storage,
        outbox: ChatOutbox(preferences),
      );
      await chat.openConversation('conversation-1');
      expect(await chat.send('conversation-1', 'نبغى نعدل الموعد'), isTrue);

      // Back online, the chat was closed meanwhile.
      api
        ..online = true
        ..refusal = const ApiException(
          'هذي المحادثة انقفلت، ما تستقبل رسائل.',
          statusCode: 409,
          serverCode: 'CONVERSATION_CLOSED',
        );
      await chat.flushOutbox();
      // Not waiting any more, and not sent again on the next try.
      expect(chat.queuedMessages, isEmpty);
      final tries = api.sentRequestIds.length;
      await chat.flushOutbox();
      expect(api.sentRequestIds, hasLength(tries));

      // The words come back once, with the reason; nothing is lost.
      final back = await chat.takeRefused('conversation-1');
      expect(back?.text, 'نبغى نعدل الموعد');
      expect(back?.reason, contains('انقفلت'));
      expect(await chat.takeRefused('conversation-1'), isNull);
    },
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    storage = AuthStorage(preferences);
    await storage.saveSession(
      accessToken: 'access-token',
      user: const SafeUser(
        id: 'user-1',
        name: 'المستخدم',
        role: 'USER',
        status: 'ACTIVE',
      ),
    );
  });

  // RA-MO-365: the socket now closes in the background; what was said while
  // it was closed is read again when it is back.
  test(
    'a socket back after a gap reads the list and the open conversation',
    () async {
      final api = _FakeChatApi(conversations: [_conversation()]);
      final realtime = _FakeRealtimeClient(storage);
      final chat = ChatProvider(
        api: api,
        realtime: realtime,
        authStorage: storage,
      );
      await chat.openConversation('conversation-1');
      final timelines = api.timelineCalls;
      final lists = api.requestedConversationCursors.length;

      realtime.onReconnected!();
      await Future<void>.delayed(Duration.zero);

      expect(api.timelineCalls, timelines + 1);
      expect(api.requestedConversationCursors.length, lists + 1);
      chat.dispose();
      expect(realtime.onReconnected, isNull);
    },
  );

  test('chat API reads one inbox row per conversation with a cursor', () async {
    final client = _ConversationApiClient();
    final page = await ChatApi(client).listConversations(cursor: 'cursor-1');

    final uri = Uri.parse(client.lastPath!);
    expect(uri.path, '/api/v1/conversations');
    expect(uri.queryParameters['cursor'], 'cursor-1');
    expect(page.items.single.id, 'conversation-api');
    expect(page.items.single.quoteRequestCount, 2);
    expect(page.nextCursor, 'cursor-2');
  });

  test('quote entry uses the read-only conversation lookup endpoint', () async {
    final client = _ConversationApiClient();

    final conversation = await ChatApi(client).conversationForQuote('quote-1');

    expect(client.lastPath, '/api/v1/quote-requests/quote-1/conversation');
    expect(conversation.id, 'conversation-api');
  });

  test(
    'a resolved quote opens its conversation before timeline loading',
    () async {
      final api = _FakeChatApi(
        conversations: [_conversation(providerJoined: false, canSend: false)],
        timelineError: const ApiException(
          aarastBackendConnectionErrorMessage,
          isNetworkFailure: true,
        ),
        timelineFailuresRemaining: 1,
      );
      final chat = ChatProvider(
        api: api,
        realtime: _FakeRealtimeClient(storage),
        authStorage: storage,
      );

      final conversation = await chat.openQuote('quote-1');

      expect(conversation?.id, 'conversation-1');
      expect(conversation?.providerJoined, isFalse);
      expect(api.timelineCalls, 0);
      expect(chat.hasConversationLoadError('conversation-1'), isFalse);
      chat.dispose();
    },
  );

  test('conversation parser distinguishes PLAN and ACCOUNT scopes', () {
    final plan = ChatConversation.fromJson(_conversationJson());
    final account = ChatConversation.fromJson(
      _conversationJson(scope: 'ACCOUNT', weddingPlan: null),
    );

    expect(plan.scope, ChatConversationScope.plan);
    expect(plan.weddingPlan?.title, 'خطة رشا ومحمد');
    expect(plan.quoteRequestCount, 2);
    expect(account.scope, ChatConversationScope.account);
    expect(account.weddingPlan, isNull);
  });

  test(
    'conversation parser tolerates stale cache fields after unification',
    () {
      final conversation = ChatConversation.fromJson({
        'id': 'conversation-from-old-cache',
        'quoteRequestId': 'legacy-quote-id',
        'provider': {'id': 'provider-1', 'businessName': 'قاعة السعادة'},
        'createdAt': '2026-07-01T00:00:00.000Z',
        'updatedAt': '2026-07-01T00:00:00.000Z',
      });

      expect(conversation.id, 'conversation-from-old-cache');
      expect(conversation.scope, ChatConversationScope.plan);
      expect(conversation.quoteRequestCount, 0);
      expect(conversation.providerJoined, isFalse);
      expect(conversation.canSend, isFalse);
      expect(conversation.permissions.canManageProviders, isFalse);
    },
  );

  test('opening a conversation loads timeline and starts realtime', () async {
    final api = _FakeChatApi(
      initialTimeline: ChatTimelinePage(items: [_eventItem()]),
    );
    final realtime = _FakeRealtimeClient(storage);
    final chat = ChatProvider(
      api: api,
      realtime: realtime,
      authStorage: storage,
    );

    await chat.openConversation('conversation-1');
    await Future<void>.delayed(Duration.zero);

    expect(realtime.connectCalls, 1);
    expect(chat.timelineFor('conversation-1'), hasLength(1));
    expect(chat.quoteRequestsFor('conversation-1'), hasLength(2));
    chat.dispose();
  });

  test('inbox pagination appends conversations without duplicates', () async {
    final api = _FakeChatApi(
      conversationPage: ChatConversationPage(
        items: [_conversation(id: 'conversation-1')],
        nextCursor: 'conversation-1',
      ),
      olderConversationPage: ChatConversationPage(
        items: [
          _conversation(id: 'conversation-1'),
          _conversation(id: 'conversation-2'),
        ],
      ),
    );
    final chat = ChatProvider(
      api: api,
      realtime: _FakeRealtimeClient(storage),
      authStorage: storage,
    );

    await chat.loadConversations();
    await chat.loadMoreConversations();

    expect(chat.conversations.map((item) => item.id), [
      'conversation-1',
      'conversation-2',
    ]);
    expect(api.requestedConversationCursors, [null, 'conversation-1']);
    chat.dispose();
  });

  test('realtime message updates unread count and last activity', () async {
    final realtime = _FakeRealtimeClient(storage);
    final chat = ChatProvider(
      api: _FakeChatApi(conversations: [_conversation()]),
      realtime: realtime,
      authStorage: storage,
    );
    await chat.initialize();
    await Future<void>.delayed(Duration.zero);

    realtime.emitMessage(_message(createdAt: DateTime.utc(2026, 7, 8)));

    expect(chat.conversations.single.unreadMessageCount, 1);
    expect(chat.conversations.single.lastMessage?.id, 'message-1');
    expect(chat.conversations.single.lastActivityAt, DateTime.utc(2026, 7, 8));
    chat.dispose();
  });

  // RA-MO-249 (batch 7): the refresh after the other side's activity put
  // the server's page in place of the timeline and left out the texts
  // still waiting to go. They vanished from view while still queued, so
  // the person typed them again and they went twice.
  test('a waiting text stays in view when the other side is active', () async {
    final preferences = await SharedPreferences.getInstance();
    final realtime = _FakeRealtimeClient(storage);
    final api = _OfflineChatApi()..rateLimited = true;
    final chat = ChatProvider(
      api: api,
      realtime: realtime,
      authStorage: storage,
      outbox: ChatOutbox(preferences),
    );
    await chat.initialize();
    await chat.openConversation('conversation-1');
    expect(await chat.send('conversation-1', 'نأكد يوم الخميس'), isTrue);
    expect(chat.queuedMessages, hasLength(1));

    api.timelinePage = ChatTimelinePage(
      items: [_eventItem(type: 'QUOTE_OFFER_RECEIVED')],
    );
    realtime.emitActivity('conversation-1');
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    final timeline = chat.timelineFor('conversation-1');
    expect(timeline.first.event?.type, 'QUOTE_OFFER_RECEIVED');
    expect(timeline.last.message?.body, 'نأكد يوم الخميس');
    expect(timeline.last.message?.queued, isTrue);
    expect(chat.queuedMessages, hasLength(1));
  });

  test('activity event refreshes the conversation timeline', () async {
    final realtime = _FakeRealtimeClient(storage);
    final api = _FakeChatApi(conversations: [_conversation()]);
    final chat = ChatProvider(
      api: api,
      realtime: realtime,
      authStorage: storage,
    );
    await chat.initialize();
    await Future<void>.delayed(Duration.zero);
    api.timelinePage = ChatTimelinePage(
      items: [_eventItem(type: 'QUOTE_OFFER_RECEIVED')],
    );

    realtime.emitActivity('conversation-1');
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(
      chat.timelineFor('conversation-1').single.event?.type,
      'QUOTE_OFFER_RECEIVED',
    );
    chat.dispose();
  });

  test('permission revocation removes private conversation state', () async {
    final realtime = _FakeRealtimeClient(storage);
    final chat = ChatProvider(
      api: _FakeChatApi(conversations: [_conversation()]),
      realtime: realtime,
      authStorage: storage,
    );
    await chat.initialize();
    await chat.openConversation('conversation-1');

    realtime.emitPermissionRevoked('conversation-1');

    expect(chat.conversations, isEmpty);
    expect(chat.timelineFor('conversation-1'), isEmpty);
    expect(chat.errorMessage, 'أُزيلت صلاحيتك على هذه المحادثة.');
    chat.dispose();
  });

  test('sender realtime echo and REST response produce one message', () async {
    final realtime = _FakeRealtimeClient(storage);
    final api = _FakeChatApi();
    api.onSend = realtime.emitMessage;
    final chat = ChatProvider(
      api: api,
      realtime: realtime,
      authStorage: storage,
    );
    await chat.initialize();
    await chat.openConversation('conversation-1');

    final sent = await chat.send('conversation-1', 'رسالة واحدة');

    expect(sent, isTrue);
    expect(
      chat
          .timelineFor('conversation-1')
          .where((item) => item.message?.id == 'message-1'),
      hasLength(1),
    );
    chat.dispose();
  });

  test(
    'session switch clears conversation, timeline and realtime rooms',
    () async {
      final realtime = _FakeRealtimeClient(storage);
      final chat = ChatProvider(
        api: _FakeChatApi(conversations: [_conversation()]),
        realtime: realtime,
        authStorage: storage,
      );
      await chat.initialize();
      await chat.openConversation('conversation-1');

      chat.syncSessionUser(null);

      expect(chat.conversations, isEmpty);
      expect(chat.timelineFor('conversation-1'), isEmpty);
      expect(realtime.resetCalls, 1);
      chat.dispose();
    },
  );

  testWidgets('timeline paginates older messages and events', (tester) async {
    final chat = ChatProvider(
      api: _FakeChatApi(
        conversations: [_conversation()],
        initialTimeline: ChatTimelinePage(
          items: [_messageItem(body: 'الرسالة الأحدث')],
          nextCursor: 'older',
        ),
        olderTimeline: ChatTimelinePage(
          items: [_eventItem(type: 'QUOTE_REQUEST_CREATED')],
        ),
      ),
      realtime: _FakeRealtimeClient(storage),
      authStorage: storage,
    );

    await tester.pumpWidget(_chatApp(chat));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('chat-load-older')));
    await tester.pumpAndSettle();

    expect(find.text('الرسالة الأحدث'), findsOneWidget);
    // f06: the request opens the conversation as the customer's message.
    expect(find.text('طلبت عرض سعر'), findsOneWidget);
    chat.dispose();
  });

  testWidgets('timeline event opens its quote request context', (tester) async {
    final chat = ChatProvider(
      api: _FakeChatApi(
        conversations: [_conversation()],
        initialTimeline: ChatTimelinePage(
          items: [_eventItem(type: 'QUOTE_OFFER_RECEIVED')],
        ),
      ),
      realtime: _FakeRealtimeClient(storage),
      authStorage: storage,
    );
    final router = GoRouter(
      initialLocation: '/chat',
      routes: [
        GoRoute(
          path: '/chat',
          builder: (_, _) => const ChatScreen(conversationId: 'conversation-1'),
        ),
        GoRoute(
          path: appRoute('/wedding-plans/:id/providers'),
          builder: (_, state) => Text(
            'quote:${state.uri.queryParameters['quoteId']}',
            textDirection: TextDirection.rtl,
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ChatProvider>.value(
        value: chat,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('conversation-event-quote_offer_received')),
    );
    await tester.pumpAndSettle();

    expect(find.text('quote:quote-1'), findsOneWidget);
    chat.dispose();
  });

  testWidgets('conversation list opens the unified conversation id', (
    tester,
  ) async {
    final chat = ChatProvider(
      api: _FakeChatApi(conversations: [_conversation()]),
      realtime: _FakeRealtimeClient(storage),
      authStorage: storage,
    );
    final router = GoRouter(
      initialLocation: '/conversations',
      routes: [
        GoRoute(
          path: appRoute('/conversations'),
          builder: (_, _) => const ConversationListView(),
        ),
        GoRoute(
          path: appRoute('/conversations/:id'),
          builder: (_, state) => Text(
            'chat:${state.pathParameters['id']}',
            textDirection: TextDirection.rtl,
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ChatProvider>.value(
        value: chat,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('قاعة السعادة'));
    await tester.pumpAndSettle();

    expect(find.text('chat:conversation-1'), findsOneWidget);
    chat.dispose();
  });

  // RA-MO-263 (batch 7): lifting a block opened the writing in a
  // conversation the server had closed for another reason.
  test('lifting a block opens writing only where the server allows', () async {
    final closed = _conversation(
      blocked: true,
      blockedByMe: true,
      canSend: false,
    );
    final api = _FakeChatApi(
      // What the server holds once the block is lifted: still closed.
      conversations: [_conversation(id: closed.id, canSend: false)],
    );
    final chat = ChatProvider(
      api: api,
      realtime: _FakeRealtimeClient(storage),
      authStorage: storage,
    );
    addTearDown(chat.dispose);
    await chat.initialize();

    expect(await chat.setBlocked(closed, false), isTrue);

    expect(api.blockedValues, [false]);
    final now = chat.conversations.where((item) => item.id == closed.id);
    expect(now.single.canSend, isFalse);
    expect(now.single.blockedByMe, isFalse);
  });

  // RA-BE-169: on the customer's side the block is its blocker's. Blocking
  // a conversation another manager already blocked keeps theirs, so the
  // phone shows the server's answer, not «ارفع الحظر» it cannot do.
  test('a block another manager holds stays theirs on this phone', () async {
    final open = _conversation();
    final api = _FakeChatApi(conversations: [open])
      ..blockAnswer = (blocked: true, blockedByMe: false);
    final chat = ChatProvider(
      api: api,
      realtime: _FakeRealtimeClient(storage),
      authStorage: storage,
    );
    addTearDown(chat.dispose);
    await chat.initialize();

    expect(await chat.setBlocked(open, true), isTrue);

    expect(api.blockedValues, [true]);
    final now = chat.conversations.where((item) => item.id == open.id);
    expect(now.single.blocked, isTrue);
    expect(now.single.blockedByMe, isFalse);
    expect(now.single.canSend, isFalse);
  });

  // RA-MO-255 (batch 7): the plan's conversations listed every conversation
  // of the account; another plan's opened as «هذي الخطة ما عادت لك».
  testWidgets('a plan\'s conversations are that plan\'s only', (tester) async {
    final other = _conversation(id: 'conversation-2');
    final chat = ChatProvider(
      api: _FakeChatApi(
        conversations: [
          _conversation(),
          ChatConversation(
            id: other.id,
            scope: other.scope,
            weddingPlan: const ChatWeddingPlan(
              id: 'plan-2',
              title: 'خطة ثانية',
            ),
            provider: const ChatProviderSummary(
              id: 'provider-2',
              businessName: 'ضيافة الأصالة',
            ),
            quoteRequestCount: 1,
            unreadMessageCount: 0,
            muted: false,
            blocked: false,
            providerJoined: true,
            canSend: true,
            permissions: other.permissions,
            lastActivityAt: other.lastActivityAt,
            createdAt: other.createdAt,
            updatedAt: other.updatedAt,
          ),
        ],
      ),
      realtime: _FakeRealtimeClient(storage),
      authStorage: storage,
    );
    await chat.initialize();
    addTearDown(chat.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<ChatProvider>.value(
        value: chat,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: ConversationListView(embedded: true, planId: 'plan-1'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('conversation-conversation-1')), findsOne);
    expect(
      find.byKey(const ValueKey('conversation-conversation-2')),
      findsNothing,
    );
    expect(find.text('ضيافة الأصالة'), findsNothing);
  });

  // UX critique: the empty list said where conversations come from with
  // no way there; it now opens «استكشف».
  testWidgets('an empty conversation list leads to «استكشف»', (tester) async {
    final chat = ChatProvider(
      api: _FakeChatApi(conversations: const []),
      realtime: _FakeRealtimeClient(storage),
      authStorage: storage,
    );
    await chat.initialize();
    addTearDown(chat.dispose);
    var explored = 0;

    await tester.pumpWidget(
      ChangeNotifierProvider<ChatProvider>.value(
        value: chat,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: ConversationListView(
              embedded: true,
              planId: 'plan-1',
              onExplore: () => explored++,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('لا محادثات بعد'), findsOneWidget);
    await tester.tap(find.text('ابحث في الدليل'));
    expect(explored, 1);
  });

  testWidgets('f08 rows say the last word, when, and how many are unread', (
    tester,
  ) async {
    final now = DateTime(2026, 10, 24, 12);
    ChatConversation row(
      String id,
      String name, {
      String? last,
      DateTime? at,
      int unread = 0,
      String? service,
    }) {
      final base = _conversation();
      return ChatConversation(
        id: id,
        scope: base.scope,
        weddingPlan: base.weddingPlan,
        provider: ChatProviderSummary(id: 'p-$id', businessName: name),
        quoteRequestCount: 1,
        unreadMessageCount: unread,
        muted: false,
        blocked: false,
        providerJoined: true,
        canSend: true,
        permissions: base.permissions,
        latestQuoteRequest: service == null
            ? null
            : ChatQuoteRequestSummary(
                id: 'q-$id',
                status: 'SENT',
                createdAt: now,
                service: ChatQuoteService(id: 's-$id', title: service),
              ),
        lastMessage: last == null
            ? null
            : ChatMessage(
                id: 'm-$id',
                conversationId: id,
                senderUserId: 'p-$id',
                body: last,
                createdAt: at!,
              ),
        lastActivityAt: at ?? now,
        createdAt: now,
        updatedAt: now,
      );
    }

    final chat = ChatProvider(
      api: _FakeChatApi(
        conversations: [
          row(
            'c1',
            'استوديو ضوء صنعاء',
            last: 'وصلك عرض: صور وفيديو',
            at: DateTime(2026, 10, 24, 10, 40),
            unread: 2,
            service: 'تصوير صور',
          ),
          row(
            'c2',
            'قاعة سبأ',
            last: 'نأكد عدد المقاعد قبل شهر',
            at: DateTime(2026, 10, 23, 9),
          ),
          row(
            'c3',
            'ضيافة الأصالة',
            last: 'تمام، العشاء 124 شخص',
            at: DateTime(2026, 10, 12, 9),
          ),
          row('c4', 'عدسة سبأ', service: 'تصوير'),
        ],
      ),
      realtime: _FakeRealtimeClient(storage),
      authStorage: storage,
    );
    await chat.initialize();
    addTearDown(chat.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<ChatProvider>.value(
        value: chat,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: ConversationListView(
              embedded: true,
              now: now,
              iconFor: (title) =>
                  title == null ? LucideIcons.store : LucideIcons.camera,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('10:40'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('أمس'), findsOneWidget);
    expect(find.text('12 أكتوبر'), findsOneWidget);
    // No last message yet: what was asked, never an invented offer.
    expect(find.text('طلبت: تصوير'), findsOneWidget);
    expect(find.byIcon(LucideIcons.camera), findsNWidgets(2));
    final unread = tester.widget<Text>(find.text('وصلك عرض: صور وفيديو'));
    final read = tester.widget<Text>(find.text('نأكد عدد المقاعد قبل شهر'));
    expect(unread.style?.fontWeight, FontWeight.w700);
    expect(read.style?.fontWeight, FontWeight.w400);
    expect(tester.takeException(), isNull);
  });

  testWidgets('provider-not-joined state disables the composer truthfully', (
    tester,
  ) async {
    final chat = ChatProvider(
      api: _FakeChatApi(
        conversations: [_conversation(providerJoined: false, canSend: false)],
      ),
      realtime: _FakeRealtimeClient(storage),
      authStorage: storage,
    );

    await tester.pumpWidget(_chatApp(chat));
    await tester.pumpAndSettle();

    expect(find.text('لا يستطيع الرد حتى يستلم صاحبه ملفه.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    chat.dispose();
  });

  testWidgets(
    'quote route opens provider-not-joined conversation in read-only mode',
    (tester) async {
      final api = _FakeChatApi(
        conversations: [_conversation(providerJoined: false, canSend: false)],
      );
      final chat = ChatProvider(
        api: api,
        realtime: _FakeRealtimeClient(storage),
        authStorage: storage,
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<ChatProvider>.value(
          value: chat,
          child: const MaterialApp(
            home: QuoteConversationEntryScreen(quoteRequestId: 'quote-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ChatScreen), findsOneWidget);
      expect(find.text('لا يستطيع الرد حتى يستلم صاحبه ملفه.'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(api.conversationForQuoteCalls, 1);
      expect(api.timelineCalls, 1);
      chat.dispose();
    },
  );

  // RA-MO-250 (batch 7): a request that is gone, or another plan's, showed
  // the generic error with «retry», which can never succeed.
  testWidgets('a request that is gone says so, and offers no retry', (
    tester,
  ) async {
    final api = _FakeChatApi()
      ..quoteError = const ApiException('Not found', statusCode: 404);
    final chat = ChatProvider(
      api: api,
      realtime: _FakeRealtimeClient(storage),
      authStorage: storage,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ChatProvider>.value(
        value: chat,
        child: const MaterialApp(
          home: QuoteConversationEntryScreen(quoteRequestId: 'quote-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('quote-conversation-gone')),
      findsOneWidget,
    );
    expect(find.text('هذه المحادثة لم تعد مفتوحة'), findsOneWidget);
    expect(find.byKey(const ValueKey('journey-list-error')), findsNothing);
    chat.dispose();
  });

  testWidgets('a server out of reach still offers the retry', (tester) async {
    final api = _FakeChatApi()
      ..quoteError = const ApiException(
        aarastBackendConnectionErrorMessage,
        isNetworkFailure: true,
      );
    final chat = ChatProvider(
      api: api,
      realtime: _FakeRealtimeClient(storage),
      authStorage: storage,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<ChatProvider>.value(
        value: chat,
        child: const MaterialApp(
          home: QuoteConversationEntryScreen(quoteRequestId: 'quote-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('quote-conversation-gone')), findsNothing);
    expect(find.byKey(const ValueKey('journey-list-error')), findsOneWidget);
    chat.dispose();
  });

  testWidgets('retry reloads chat after one transient timeline failure', (
    tester,
  ) async {
    final api = _FakeChatApi(
      conversations: [_conversation()],
      initialTimeline: ChatTimelinePage(items: [_eventItem()]),
      timelineError: const ApiException(
        aarastBackendConnectionErrorMessage,
        isNetworkFailure: true,
      ),
      timelineFailuresRemaining: 1,
    );
    final chat = ChatProvider(
      api: api,
      realtime: _FakeRealtimeClient(storage),
      authStorage: storage,
    );

    await tester.pumpWidget(_chatApp(chat));
    await tester.pumpAndSettle();

    expect(find.text('لم نتمكن من التحميل'), findsOneWidget);
    expect(find.text('أعد المحاولة'), findsOneWidget);

    await tester.tap(find.text('أعد المحاولة'));
    await tester.pumpAndSettle();

    expect(find.text('طلبت عرض سعر'), findsOneWidget);
    expect(chat.hasConversationLoadError('conversation-1'), isFalse);
    expect(api.timelineCalls, 2);
    chat.dispose();
  });

  testWidgets('an unopened conversation loads instead of reading empty', (
    tester,
  ) async {
    final gate = Completer<void>();
    final api = _GatedTimelineApi(gate, conversations: [_conversation()]);
    final chat = ChatProvider(
      api: api,
      realtime: _FakeRealtimeClient(storage),
      authStorage: storage,
    );

    // The very first frame, before the conversation is even asked for.
    await tester.pumpWidget(_chatApp(chat));

    expect(find.byKey(const ValueKey('journey-list-loading')), findsOneWidget);
    expect(find.text('لا رسائل بعد'), findsNothing);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('لا رسائل بعد'), findsOneWidget);
    chat.dispose();
  });

  testWidgets('a swapped plan chat store opens the same conversation again', (
    tester,
  ) async {
    ChatProvider store(String body) => ChatProvider(
      api: _FakeChatApi(
        conversations: [_conversation()],
        initialTimeline: ChatTimelinePage(items: [_messageItem(body: body)]),
      ),
      realtime: _FakeRealtimeClient(storage),
      authStorage: storage,
    );
    final first = store('قبل اختيار الخطة');
    final second = store('بعد اختيار الخطة');
    final current = ValueNotifier<ChatProvider>(first);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: ValueListenableBuilder<ChatProvider>(
          valueListenable: current,
          builder: (_, chat, _) => ChangeNotifierProvider<ChatProvider>.value(
            value: chat,
            child: const ChatScreen(conversationId: 'conversation-1'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('قبل اختيار الخطة'), findsOneWidget);

    current.value = second;
    await tester.pumpAndSettle();

    expect(find.text('بعد اختيار الخطة'), findsOneWidget);
    expect(find.text('لا رسائل بعد'), findsNothing);
    expect(find.text('قاعة السعادة'), findsOneWidget);
    first.dispose();
    second.dispose();
    current.dispose();
  });

  testWidgets('a swapped plan chat store loads the conversation list again', (
    tester,
  ) async {
    final firstApi = _FakeChatApi(conversations: [_conversation()]);
    final secondApi = _FakeChatApi(conversations: [_conversation()]);
    ChatProvider store(_FakeChatApi api) => ChatProvider(
      api: api,
      realtime: _FakeRealtimeClient(storage),
      authStorage: storage,
    );
    final first = store(firstApi);
    final second = store(secondApi);
    final current = ValueNotifier<ChatProvider>(first);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: ValueListenableBuilder<ChatProvider>(
          valueListenable: current,
          builder: (_, chat, _) => ChangeNotifierProvider<ChatProvider>.value(
            value: chat,
            child: const ConversationListView(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    current.value = second;
    await tester.pumpAndSettle();

    expect(firstApi.requestedConversationCursors, [null]);
    expect(secondApi.requestedConversationCursors, [null]);
    expect(find.text('قاعة السعادة'), findsOneWidget);
    first.dispose();
    second.dispose();
    current.dispose();
  });

  group('Task 4: outbox, missed messages, offer card', () {
    ChatOutboxMessage waiting(String conversationId, String text) =>
        ChatOutboxMessage(
          localId: 'local-$conversationId-$text',
          conversationId: conversationId,
          body: text,
          clientRequestId: 'req-$conversationId-$text',
          createdAt: DateTime.utc(2026, 7, 7, 12),
        );

    Future<(ChatProvider, _RoutedSendApi, ChatOutbox, _Clock)> outboxOf(
      List<ChatOutboxMessage> messages,
    ) async {
      final preferences = await SharedPreferences.getInstance();
      final outbox = ChatOutbox(preferences);
      await outbox.write('user-1', messages);
      final api = _RoutedSendApi();
      final clock = _Clock(DateTime.utc(2026, 7, 7, 13));
      final chat = ChatProvider(
        api: api,
        realtime: _FakeRealtimeClient(storage),
        authStorage: storage,
        outbox: outbox,
        now: clock.call,
      );
      return (chat, api, outbox, clock);
    }

    test(
      'RA-MO-347: a conversation that is down does not stop the others',
      () async {
        final (chat, api, outbox, _) = await outboxOf([
          waiting('conversation-a', 'أول'),
          waiting('conversation-b', 'ثاني'),
          waiting('conversation-a', 'ثالث'),
        ]);
        api.down['conversation-a'] = const ApiException(
          aarastBackendConnectionErrorMessage,
          isNetworkFailure: true,
        );

        await chat.flushOutbox();

        expect(api.sent, ['conversation-a:أول', 'conversation-b:ثاني']);
        // Still queued, and in the order written.
        expect(outbox.read('user-1').map((item) => item.body), ['أول', 'ثالث']);
        chat.dispose();
      },
    );

    test(
      'RA-MO-347: a refused message fails with its words kept, the rest go',
      () async {
        final (chat, api, outbox, _) = await outboxOf([
          waiting('conversation-a', 'أول'),
          waiting('conversation-b', 'ثاني'),
          waiting('conversation-a', 'ثالث'),
        ]);
        api.down['conversation-a'] = const ApiException(
          'ما تقدر ترسل',
          statusCode: 403,
        );

        await chat.flushOutbox();

        expect(api.sent, [
          'conversation-a:أول',
          'conversation-b:ثاني',
          'conversation-a:ثالث',
        ]);
        expect(outbox.read('user-1').every((item) => item.isRefused), isTrue);
        final refused = await chat.takeRefused('conversation-a');
        expect(refused?.text, 'أول\nثالث');
        chat.dispose();
      },
    );

    // C-1: a message whose first send failed after the server committed
    // it is answered, on its resend, IDEMPOTENCY_OUTCOME_UNKNOWN for good.
    // It fails with its words kept and no longer holds its conversation.
    test('C-1: a message whose outcome is unknown fails with its words and '
        'the reason, and the conversation goes on', () async {
      final (chat, api, outbox, _) = await outboxOf([
        waiting('conversation-a', 'أول'),
        waiting('conversation-b', 'ثاني'),
      ]);
      final path = '/api/v1/conversations/conversation-a/messages';
      api.down['conversation-a'] = ApiException.fromDio(
        DioException(
          requestOptions: RequestOptions(path: path, method: 'POST'),
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: RequestOptions(path: path, method: 'POST'),
            statusCode: 409,
            data: {
              'statusCode': 409,
              'code': 'IDEMPOTENCY_OUTCOME_UNKNOWN',
              'message':
                  'ما ندري إذا انحفظ هذا التعديل. شيك وإذا ما انحفظ سوّه من جديد',
            },
          ),
        ),
      );

      await chat.flushOutbox();

      expect(api.sent, ['conversation-a:أول', 'conversation-b:ثاني']);
      expect(outbox.read('user-1').single.isRefused, isTrue);
      api.down.clear();
      await chat.flushOutbox();
      expect(api.sent, hasLength(2), reason: 'a refused message is not resent');
      final refused = await chat.takeRefused('conversation-a');
      expect(refused?.text, 'أول');
      expect(refused?.reason, contains('ما ندري إذا انحفظ'));
      expect(outbox.read('user-1'), isEmpty);
      chat.dispose();
    });

    test(
      'RA-MO-347: a transient failure waits, with a longer wait each time',
      () async {
        final (chat, api, outbox, clock) = await outboxOf([
          waiting('conversation-a', 'أول'),
        ]);
        api.down['conversation-a'] = const ApiException(
          'ازدحام',
          statusCode: 503,
        );

        await chat.flushOutbox();
        await chat.flushOutbox();
        expect(api.sent, hasLength(1), reason: 'still inside the first wait');

        clock.advance(const Duration(seconds: 3));
        await chat.flushOutbox();
        expect(api.sent, hasLength(2));

        clock.advance(const Duration(seconds: 3));
        await chat.flushOutbox();
        expect(api.sent, hasLength(2), reason: 'the second wait is longer');

        api.down.clear();
        clock.advance(const Duration(seconds: 60));
        await chat.flushOutbox();
        expect(outbox.read('user-1'), isEmpty);
        chat.dispose();
      },
    );

    test('RA-MO-346: a socket back reads every held conversation, not only '
        'the open one', () async {
      final api = _FakeChatApi(
        conversations: [
          _conversation(id: 'conversation-1'),
          _conversation(id: 'conversation-2'),
        ],
        initialTimeline: ChatTimelinePage(items: [_messageItem()]),
      );
      final realtime = _FakeRealtimeClient(storage);
      final chat = ChatProvider(
        api: api,
        realtime: realtime,
        authStorage: storage,
      );
      await chat.openConversation('conversation-1');
      await chat.openConversation('conversation-2');
      expect(chat.timelineFor('conversation-1'), hasLength(1));

      api.timelinePage = ChatTimelinePage(
        items: [
          _messageItem(),
          ChatTimelineItem.fromJson({
            'kind': 'MESSAGE',
            'occurredAt': '2026-07-07T12:05:00.000Z',
            'message': {
              'id': 'message-2',
              'conversationId': 'conversation-1',
              'senderUserId': 'provider-user-1',
              'body': 'وصلت وانت برا',
              'createdAt': '2026-07-07T12:05:00.000Z',
            },
          }),
        ],
      );
      realtime.onReconnected!();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(chat.timelineFor('conversation-1').map((item) => item.serverId), [
        'message-1',
        'message-2',
      ]);
      chat.dispose();
    });

    test(
      'RA-MO-346: the refresh keeps the older pages already loaded',
      () async {
        final api = _FakeChatApi(
          conversations: [_conversation()],
          initialTimeline: ChatTimelinePage(
            items: [_messageItem()],
            nextCursor: 'older',
          ),
          olderTimeline: ChatTimelinePage(
            items: [_eventItem(type: 'QUOTE_REQUEST_CREATED')],
          ),
        );
        final realtime = _FakeRealtimeClient(storage);
        final chat = ChatProvider(
          api: api,
          realtime: realtime,
          authStorage: storage,
        );
        await chat.openConversation('conversation-1');
        await chat.loadOlder('conversation-1');
        expect(chat.timelineFor('conversation-1'), hasLength(2));

        realtime.onReconnected!();
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        expect(chat.timelineFor('conversation-1'), hasLength(2));
        expect(
          chat.timelineFor('conversation-1').first.event?.type,
          'QUOTE_REQUEST_CREATED',
        );
        chat.dispose();
      },
    );

    test('RA-MO-350: a message that comes late takes its place in the '
        'server order', () async {
      final realtime = _FakeRealtimeClient(storage);
      final chat = ChatProvider(
        api: _FakeChatApi(
          conversations: [_conversation()],
          initialTimeline: ChatTimelinePage(items: [_messageItem()]),
        ),
        realtime: realtime,
        authStorage: storage,
      );
      await chat.openConversation('conversation-1');

      realtime.emitMessage(
        _message(id: 'message-3', createdAt: DateTime.utc(2026, 7, 7, 12, 10)),
      );
      realtime.emitMessage(
        _message(id: 'message-2', createdAt: DateTime.utc(2026, 7, 7, 12, 5)),
      );
      // Same time as message-2: the id breaks the tie.
      realtime.emitMessage(
        _message(id: 'message-2b', createdAt: DateTime.utc(2026, 7, 7, 12, 5)),
      );

      expect(chat.timelineFor('conversation-1').map((item) => item.serverId), [
        'message-1',
        'message-2',
        'message-2b',
        'message-3',
      ]);
      chat.dispose();
    });

    test(
      'RA-MO-347: the cached offers are applied while the server answers',
      () async {
        final api = _CachedQuotesApi();
        final chat = ChatProvider(
          api: api,
          realtime: _FakeRealtimeClient(storage),
          authStorage: storage,
        );
        final opening = chat.openConversation('conversation-1');
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        expect(
          chat.quoteRequestsFor('conversation-1').single.offers,
          hasLength(1),
        );
        api.release.complete();
        await opening;
        chat.dispose();
      },
    );

    group('offer card', () {
      ChatProvider chatWith({List<ChatQuoteRequestSummary>? requests}) =>
          ChatProvider(
            api: _FakeChatApi(
              conversations: [_conversation()],
              initialTimeline: ChatTimelinePage(
                items: [
                  ChatTimelineItem.fromJson({
                    'kind': 'EVENT',
                    'occurredAt': '2026-07-07T13:00:00.000Z',
                    'event': {
                      'id': 'event-offer',
                      'conversationId': 'conversation-1',
                      'quoteRequestId': 'quote-1',
                      'quoteOfferId': 'offer-1',
                      'type': 'QUOTE_OFFER_RECEIVED',
                      'occurredAt': '2026-07-07T13:00:00.000Z',
                      'data': {
                        'title': 'عرض التصوير',
                        'amount': '300000',
                        'currency': 'YER',
                      },
                    },
                  }),
                ],
              ),
              quoteRequestItems: requests,
            ),
            realtime: _FakeRealtimeClient(storage),
            authStorage: storage,
          );

      testWidgets('RA-MO-347: an offer not loaded never offers «اقبل العرض»', (
        tester,
      ) async {
        final chat = chatWith();
        await tester.pumpWidget(_chatApp(chat));
        await tester.pumpAndSettle();

        expect(find.text('اقبل العرض'), findsNothing);
        expect(find.text('قارن'), findsNothing);
        expect(find.text('لم يظهر العرض'), findsOneWidget);
        chat.dispose();
      });

      // UX critique (chat.png): the conversation's requests were read, but
      // the offer's request was not among them, and the card said
      // «نحمّل العرض…» for ever. Read is read: it says the offer did not
      // show, and still names what the event carries.
      testWidgets('an offer whose request is not among those read does not '
          'load for ever', (tester) async {
        final chat = chatWith(requests: const []);
        await tester.pumpWidget(_chatApp(chat));
        await tester.pumpAndSettle();

        expect(find.text('نحمّل العرض…'), findsNothing);
        expect(find.text('لم يظهر العرض'), findsOneWidget);
        expect(find.textContaining(facts('عرض التصوير')), findsOneWidget);
        expect(find.text('اقبل العرض'), findsNothing);
        chat.dispose();
      });

      testWidgets('RA-MO-330: an offer with no price shows the one the event '
          'carries', (tester) async {
        final chat = chatWith(
          requests: [
            ChatQuoteRequestSummary(
              id: 'quote-1',
              status: 'RESPONDED',
              createdAt: DateTime.utc(2026, 7, 7),
              offers: const [ChatQuoteOffer(id: 'offer-1', status: 'PENDING')],
            ),
          ],
        );
        await tester.pumpWidget(_chatApp(chat));
        await tester.pumpAndSettle();

        expect(find.textContaining(facts('عرض التصوير')), findsOneWidget);
        expect(find.textContaining('300,000'), findsOneWidget);
        // A pending offer that is read does offer both ways forward.
        expect(find.text('اقبل العرض'), findsOneWidget);
        expect(find.text('قارن'), findsOneWidget);
        chat.dispose();
      });

      testWidgets('RA-MO-347: an accepted offer offers nothing to accept', (
        tester,
      ) async {
        final chat = chatWith(
          requests: [
            ChatQuoteRequestSummary(
              id: 'quote-1',
              status: 'ACCEPTED',
              createdAt: DateTime.utc(2026, 7, 7),
              offers: const [
                ChatQuoteOffer(
                  id: 'offer-1',
                  status: 'ACCEPTED',
                  amount: '300000',
                  currency: 'YER',
                ),
              ],
            ),
          ],
        );
        await tester.pumpWidget(_chatApp(chat));
        await tester.pumpAndSettle();

        expect(find.text('قُبل'), findsOneWidget);
        expect(find.text('اقبل العرض'), findsNothing);
        chat.dispose();
      });
    });

    testWidgets('RA-MO-350: a picture alone is not captioned «صورة» on '
        'screen, only for a screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      final chat = ChatProvider(
        api: _FakeChatApi(
          conversations: [_conversation()],
          initialTimeline: ChatTimelinePage(
            items: [
              ChatTimelineItem.pending(
                ChatMessage(
                  id: 'message-img',
                  conversationId: 'conversation-1',
                  senderUserId: 'provider-user-1',
                  body: 'صورة',
                  createdAt: DateTime.utc(2026, 7, 7, 12),
                  attachments: [
                    ChatAttachment(
                      id: 'att-1',
                      url: 'https://example.invalid/a.png',
                      contentType: 'image/png',
                      byteSize: 10,
                      expiresAt: appNow().add(const Duration(days: 1)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        realtime: _FakeRealtimeClient(storage),
        authStorage: storage,
      );
      await tester.pumpWidget(_chatApp(chat));
      await tester.pumpAndSettle();

      expect(find.text('صورة'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(IndexedSemantics),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.label == 'صورة',
          ),
        ),
        findsOneWidget,
      );
      handle.dispose();
      chat.dispose();
    });
  });

  group('f06 conversation', () {
    final now = DateTime(2026, 10, 20, 9);

    _FakeChatApi studioApi() => _FakeChatApi(
      conversations: [_conversation()],
      initialTimeline: ChatTimelinePage(
        items: [
          _eventItem(),
          _messageItem(
            body:
                'وعليكم السلام، مبروك مقدمًا. اليوم فاضي عندنا، أرسلنا لك العرض',
          ),
          ChatTimelineItem.fromJson({
            'kind': 'EVENT',
            'occurredAt': '2026-07-07T13:00:00.000Z',
            'event': {
              'id': 'event-offer',
              'conversationId': 'conversation-1',
              'quoteRequestId': 'quote-1',
              'quoteOfferId': 'offer-1',
              'type': 'QUOTE_OFFER_RECEIVED',
              'occurredAt': '2026-07-07T13:00:00.000Z',
            },
          }),
        ],
      ),
      quoteRequestItems: [
        ChatQuoteRequestSummary(
          id: 'quote-1',
          status: 'RESPONDED',
          createdAt: DateTime.utc(2026, 7, 7),
          service: const ChatQuoteService(id: 'service-1', title: 'تصوير'),
          message: 'السلام عليكم، نشتي تصوير زفاف يوم 21 يناير في قاعة سبأ',
          offers: [
            ChatQuoteOffer(
              id: 'offer-1',
              status: 'PENDING',
              title: 'صور وفيديو',
              message: 'مصورين · فيلم 10 دقائق · ألبوم مطبوع',
              amount: '550000',
              currency: 'YER',
              validUntil: now.add(const Duration(days: 6)),
            ),
          ],
        ),
      ],
    );

    Widget studioApp(ChatProvider chat) =>
        ChangeNotifierProvider<ChatProvider>.value(
          value: chat,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: ChatScreen(
                conversationId: 'conversation-1',
                now: now,
                providerLine: (_, providerId) async =>
                    providerId == 'provider-1' ? 'يرد عادة خلال ساعتين' : null,
              ),
            ),
          ),
        );

    testWidgets('request, reply and offer read as the design', (tester) async {
      final chat = ChatProvider(
        api: studioApi(),
        realtime: _FakeRealtimeClient(storage),
        authStorage: storage,
      );

      await tester.pumpWidget(studioApp(chat));
      await tester.pumpAndSettle();

      expect(find.text('قاعة السعادة'), findsOneWidget);
      expect(find.text('يرد عادة خلال ساعتين'), findsOneWidget);
      expect(
        find.text('السلام عليكم، نشتي تصوير زفاف يوم 21 يناير في قاعة سبأ'),
        findsOneWidget,
      );
      expect(find.text('وصلك عرض'), findsOneWidget);
      expect(find.text('ينتهي بعد 6 أيام'), findsOneWidget);
      expect(find.text(facts('صور وفيديو · 550,000\u00a0ر.ي')), findsOneWidget);
      expect(find.text('مصورين · فيلم 10 دقائق · ألبوم مطبوع'), findsOneWidget);
      expect(find.text('اقبل العرض'), findsOneWidget);
      expect(find.text('قارن'), findsOneWidget);
      // Changed on purpose (critique د2): one kind of dots in the hint.
      expect(find.text('اكتب رسالتك…'), findsOneWidget);
      // Nothing the design does not show: no avatar, no menu button, no
      // formal event cards or read receipts.
      expect(find.byType(CircleAvatar), findsNothing);
      expect(find.byIcon(LucideIcons.moreVertical), findsNothing);
      expect(find.text('وصل عرض سعر جديد'), findsNothing);
      expect(find.text('تمت القراءة'), findsNothing);
      chat.dispose();
    });

    testWidgets('the name opens w32: mute, report, block', (tester) async {
      final api = studioApi();
      final chat = ChatProvider(
        api: api,
        realtime: _FakeRealtimeClient(storage),
        authStorage: storage,
      );

      await tester.pumpWidget(studioApp(chat));
      await tester.pumpAndSettle();
      await tester.tap(find.text('قاعة السعادة'));
      await tester.pumpAndSettle();

      expect(find.text('كتم المحادثة'), findsOneWidget);
      expect(find.text('الرسائل تصل بلا إشعار'), findsOneWidget);
      // Changed on purpose (critique د1): said without a verb to a man or a
      // woman, the couple's and the provider's menu alike.
      expect(find.text('الإبلاغ عن مشكلة'), findsOneWidget);
      expect(find.text('تأخير، كلام غير لائق، احتيال'), findsOneWidget);
      expect(find.text('احظر المزوّد'), findsOneWidget);
      expect(find.text('لا يستطيع مراسلتك'), findsOneWidget);
      expect(
        // Changed on purpose (UX critique): Arabic quotes, not English ones.
        find.text('الحظر لا يلغي الحجز المؤكد. ألغه من «الحجوزات» إن أردت.'),
        findsOneWidget,
      );

      await tester.tap(find.byType(JourneyToggle));
      await tester.pumpAndSettle();
      expect(api.mutedValues, [true]);
      expect(
        tester.widget<JourneyToggle>(find.byType(JourneyToggle)).value,
        isTrue,
      );

      await tester.tap(find.text('الإبلاغ عن مشكلة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('احتيال'));
      await tester.pumpAndSettle();
      expect(api.reports, ['احتيال']);
      chat.dispose();
    });
  });

  testWidgets('failed send keeps timeline clean and shows backend error', (
    tester,
  ) async {
    final chat = ChatProvider(
      api: _FakeChatApi(
        conversations: [_conversation()],
        sendError: const ApiException('تعذر إرسال الرسالة الحين.'),
      ),
      realtime: _FakeRealtimeClient(storage),
      authStorage: storage,
    );

    await tester.pumpWidget(_chatApp(chat));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'رسالة لن تصل');
    await tester.tap(find.byIcon(LucideIcons.send));
    await tester.pumpAndSettle();

    expect(find.text('تعذر إرسال الرسالة الحين.'), findsOneWidget);
    expect(chat.timelineFor('conversation-1'), isEmpty);
    chat.dispose();
  });

  test('realtime read receipt updates the sent-message state', () async {
    final realtime = _FakeRealtimeClient(storage);
    final chat = ChatProvider(
      api: _FakeChatApi(conversations: [_conversation()]),
      realtime: realtime,
      authStorage: storage,
    );
    await chat.initialize();
    final sent = _message(senderUserId: 'user-1');

    realtime.emitRead(
      'conversation-1',
      'provider-user-1',
      DateTime.utc(2026, 7, 7, 12, 1),
    );

    expect(chat.isMessageRead(sent), isTrue);
    chat.dispose();
  });
}

Widget _chatApp(ChatProvider chat) =>
    ChangeNotifierProvider<ChatProvider>.value(
      value: chat,
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const ChatScreen(conversationId: 'conversation-1'),
      ),
    );

ChatConversation _conversation({
  String id = 'conversation-1',
  ChatConversationScope scope = ChatConversationScope.plan,
  bool blocked = false,
  bool blockedByMe = false,
  bool blockedByCounterpart = false,
  bool providerJoined = true,
  bool canSend = true,
}) => ChatConversation(
  id: id,
  scope: scope,
  weddingPlan: scope == ChatConversationScope.plan
      ? const ChatWeddingPlan(id: 'plan-1', title: 'خطة رشا ومحمد')
      : null,
  provider: const ChatProviderSummary(
    id: 'provider-1',
    businessName: 'قاعة السعادة',
  ),
  counterpart: const ChatUser(id: 'provider-user-1', name: 'المزوّد'),
  quoteRequestCount: 2,
  unreadMessageCount: 0,
  muted: false,
  blocked: blocked,
  blockedByMe: blockedByMe,
  blockedByCounterpart: blockedByCounterpart,
  providerJoined: providerJoined,
  canSend: canSend,
  permissions: const ChatConversationPermissions(
    canManageProviders: true,
    canViewMoney: false,
    canManageMoney: false,
    canViewContact: true,
  ),
  lastActivityAt: DateTime.utc(2026, 7, 7),
  createdAt: DateTime.utc(2026, 7, 7),
  updatedAt: DateTime.utc(2026, 7, 7),
);

ChatMessage _message({
  String id = 'message-1',
  String senderUserId = 'provider-user-1',
  String body = 'رسالة واحدة',
  DateTime? createdAt,
}) => ChatMessage(
  id: id,
  conversationId: 'conversation-1',
  senderUserId: senderUserId,
  body: body,
  createdAt: createdAt ?? DateTime.utc(2026, 7, 7, 12),
);

ChatTimelineItem _messageItem({String body = 'رسالة واحدة'}) =>
    ChatTimelineItem.fromJson({
      'kind': 'MESSAGE',
      'occurredAt': '2026-07-07T12:00:00.000Z',
      'message': {
        'id': 'message-1',
        'conversationId': 'conversation-1',
        'senderUserId': 'provider-user-1',
        'body': body,
        'createdAt': '2026-07-07T12:00:00.000Z',
      },
    });

ChatTimelineItem _eventItem({String type = 'QUOTE_REQUEST_CREATED'}) =>
    ChatTimelineItem.fromJson({
      'kind': 'EVENT',
      'occurredAt': '2026-07-07T11:00:00.000Z',
      'event': {
        'id': 'event-$type',
        'conversationId': 'conversation-1',
        'quoteRequestId': 'quote-1',
        'type': type,
        'occurredAt': '2026-07-07T11:00:00.000Z',
      },
    });

Map<String, dynamic> _conversationJson({
  String scope = 'PLAN',
  Map<String, dynamic>? weddingPlan = const {
    'id': 'plan-1',
    'title': 'خطة رشا ومحمد',
  },
}) => {
  'id': 'conversation-api',
  'scope': scope,
  'weddingPlan': weddingPlan,
  'provider': {'id': 'provider-1', 'businessName': 'قاعة السعادة'},
  'counterpart': {'id': 'provider-user-1', 'name': 'المزوّد'},
  'quoteRequestCount': 2,
  'unreadMessageCount': 0,
  'muted': false,
  'blocked': false,
  'providerJoined': true,
  'canSend': true,
  'permissions': {
    'canManageProviders': true,
    'canViewMoney': false,
    'canManageMoney': false,
    'canViewContact': true,
  },
  'lastActivityAt': '2026-07-11T00:00:00.000Z',
  'createdAt': '2026-07-11T00:00:00.000Z',
  'updatedAt': '2026-07-11T00:00:00.000Z',
};

/// G38: a chat API with no network until [online] is set.
class _OfflineChatApi extends _FakeChatApi {
  _OfflineChatApi()
    : super(conversations: [_conversation(id: 'conversation-1')]);

  bool online = false;

  /// RA-BE-81: online, but the server asks to wait (too many in a minute).
  bool rateLimited = false;

  /// RA-BE-95: online, and the server refuses the message for good.
  ApiException? refusal;
  final List<String?> sentRequestIds = [];

  @override
  Future<ChatMessage> send(
    String conversationId, {
    required String body,
    List<MediaUploadTicket> attachments = const [],
    String? clientRequestId,
  }) async {
    sentRequestIds.add(clientRequestId);
    if (rateLimited) {
      throw const ApiException(
        'رسائل كثيرة في دقيقة وحدة. الرسالة تنرسل بعد شوي.',
        statusCode: 429,
      );
    }
    if (!online) {
      throw const ApiException(
        aarastBackendConnectionErrorMessage,
        isNetworkFailure: true,
      );
    }
    if (refusal != null) throw refusal!;
    return _message(senderUserId: 'user-1', body: body);
  }
}

class _FakeChatApi extends ChatApi {
  _FakeChatApi({
    this.conversations = const [],
    this.conversationPage,
    this.olderConversationPage,
    this.initialTimeline = const ChatTimelinePage(items: []),
    this.olderTimeline = const ChatTimelinePage(items: []),
    this.timelineError,
    this.timelineFailuresRemaining = 0,
    this.sendError,
    this.quoteRequestItems,
  }) : super(ApiClient(tokenProvider: () async => null));

  final List<ChatQuoteRequestSummary>? quoteRequestItems;
  final List<bool> mutedValues = [];
  final List<String> reports = [];

  @override
  Future<void> setMuted(String conversationId, bool enabled) async {
    mutedValues.add(enabled);
  }

  @override
  Future<void> report(String conversationId, String reason) async {
    reports.add(reason);
  }

  final List<bool> blockedValues = [];

  /// What the server answers a block; by default, what was asked.
  ({bool blocked, bool blockedByMe})? blockAnswer;

  @override
  Future<({bool blocked, bool blockedByMe})> setBlocked(
    String conversationId,
    bool enabled,
  ) async {
    blockedValues.add(enabled);
    return blockAnswer ?? (blocked: enabled, blockedByMe: enabled);
  }

  final List<ChatConversation> conversations;
  final ChatConversationPage? conversationPage;
  final ChatConversationPage? olderConversationPage;
  final ChatTimelinePage initialTimeline;
  ChatTimelinePage? _timelineOverride;
  ChatTimelinePage get timelinePage => _timelineOverride ?? initialTimeline;
  set timelinePage(ChatTimelinePage value) => _timelineOverride = value;
  final ChatTimelinePage olderTimeline;
  final ApiException? timelineError;
  int timelineFailuresRemaining;
  final ApiException? sendError;
  void Function(ChatMessage message)? onSend;
  int markReadCalls = 0;
  int timelineCalls = 0;
  int conversationForQuoteCalls = 0;
  ApiException? quoteError;
  final List<String?> requestedConversationCursors = [];

  @override
  Future<ChatConversation> conversationForQuote(String quoteRequestId) async {
    conversationForQuoteCalls += 1;
    if (quoteError != null) throw quoteError!;
    return conversations.isNotEmpty ? conversations.first : _conversation();
  }

  @override
  Future<ChatConversation> getConversation(String conversationId) async {
    for (final conversation in conversations) {
      if (conversation.id == conversationId) return conversation;
    }
    return _conversation(id: conversationId);
  }

  @override
  Future<ChatConversationPage> listConversations({String? cursor}) async {
    requestedConversationCursors.add(cursor);
    if (cursor != null && olderConversationPage != null) {
      return olderConversationPage!;
    }
    return conversationPage ?? ChatConversationPage(items: conversations);
  }

  @override
  Future<ChatTimelinePage> timeline(
    String conversationId, {
    String? cursor,
  }) async {
    timelineCalls += 1;
    if (timelineFailuresRemaining > 0) {
      timelineFailuresRemaining -= 1;
      throw timelineError ??
          const ApiException(
            aarastBackendConnectionErrorMessage,
            isNetworkFailure: true,
          );
    }
    return cursor == null ? timelinePage : olderTimeline;
  }

  @override
  Future<ChatQuoteRequestPage> quoteRequests(String conversationId) async =>
      ChatQuoteRequestPage(
        items:
            quoteRequestItems ??
            [
              ChatQuoteRequestSummary(
                id: 'quote-1',
                status: 'SENT',
                createdAt: DateTime.utc(2026, 7, 7),
              ),
              ChatQuoteRequestSummary(
                id: 'quote-2',
                status: 'ACCEPTED',
                createdAt: DateTime.utc(2026, 7, 8),
              ),
            ],
      );

  @override
  Future<ChatMessage> send(
    String conversationId, {
    required String body,
    List<MediaUploadTicket> attachments = const [],
    String? clientRequestId,
  }) async {
    if (sendError != null) throw sendError!;
    final message = _message(senderUserId: 'user-1', body: body);
    onSend?.call(message);
    return message;
  }

  @override
  Future<void> markRead(String conversationId) async {
    markReadCalls += 1;
  }
}

class _ConversationApiClient extends ApiClient {
  _ConversationApiClient() : super(tokenProvider: () async => null);

  String? lastPath;

  @override
  Future<Map<String, dynamic>> getJson(String path) async {
    lastPath = path;
    if (path == '/api/v1/quote-requests/quote-1/conversation' ||
        path == '/api/v1/conversations/conversation-api') {
      return _conversationJson();
    }
    return {
      'items': [_conversationJson()],
      'nextCursor': 'cursor-2',
    };
  }
}

class _FakeRealtimeClient extends ChatRealtimeClient {
  _FakeRealtimeClient(super.authStorage);

  final List<String> joinedConversationIds = [];
  void Function(ChatMessage message)? _onMessage;
  void Function(String conversationId)? _onActivity;
  void Function(String conversationId)? _onPermissionRevoked;
  void Function(String conversationId, String userId, DateTime? lastReadAt)?
  _onRead;
  int connectCalls = 0;
  int resetCalls = 0;

  @override
  Future<void> connect({
    required void Function(ChatMessage message) onMessage,
    required void Function(String conversationId, String messageId)
    onMessageAvailable,
    required void Function(String conversationId) onActivityAvailable,
    required void Function(String conversationId) onPermissionRevoked,
    required void Function(
      String conversationId,
      String userId,
      DateTime? lastReadAt,
    )
    onRead,
  }) async {
    connectCalls += 1;
    _onMessage = onMessage;
    _onActivity = onActivityAvailable;
    _onPermissionRevoked = onPermissionRevoked;
    _onRead = onRead;
  }

  @override
  void join(String conversationId) {
    if (!joinedConversationIds.contains(conversationId)) {
      joinedConversationIds.add(conversationId);
    }
  }

  void emitMessage(ChatMessage message) => _onMessage?.call(message);

  void emitActivity(String conversationId) => _onActivity?.call(conversationId);

  void emitPermissionRevoked(String conversationId) =>
      _onPermissionRevoked?.call(conversationId);

  void emitRead(String conversationId, String userId, DateTime lastReadAt) {
    _onRead?.call(conversationId, userId, lastReadAt);
  }

  @override
  void reset() {
    resetCalls += 1;
    joinedConversationIds.clear();
  }
}

class _GatedTimelineApi extends _FakeChatApi {
  _GatedTimelineApi(this.gate, {super.conversations});

  final Completer<void> gate;

  @override
  Future<ChatTimelinePage> timeline(
    String conversationId, {
    String? cursor,
  }) async {
    await gate.future;
    return super.timeline(conversationId, cursor: cursor);
  }
}

class _Clock {
  _Clock(this._at);
  DateTime _at;
  DateTime call() => _at;
  void advance(Duration by) => _at = _at.add(by);
}

/// A chat API whose sends go by conversation: those in [down] fail with
/// their error, the others are answered.
class _RoutedSendApi extends _FakeChatApi {
  _RoutedSendApi() : super();

  final Map<String, ApiException> down = {};
  final List<String> sent = [];

  @override
  Future<ChatMessage> send(
    String conversationId, {
    required String body,
    List<MediaUploadTicket> attachments = const [],
    String? clientRequestId,
  }) async {
    sent.add('$conversationId:$body');
    final error = down[conversationId];
    if (error != null) throw error;
    return _message(
      id: 'sent-${sent.length}',
      senderUserId: 'user-1',
      body: body,
    );
  }
}

/// The phone holds the conversation's requests; the server has not answered.
class _CachedQuotesApi extends _FakeChatApi {
  _CachedQuotesApi() : super(conversations: [_conversation()]);

  final release = Completer<void>();

  @override
  Future<ChatQuoteRequestPage?> cachedQuoteRequests(
    String conversationId,
  ) async => ChatQuoteRequestPage(
    items: [
      ChatQuoteRequestSummary(
        id: 'quote-1',
        status: 'RESPONDED',
        createdAt: DateTime.utc(2026, 7, 7),
        offers: const [ChatQuoteOffer(id: 'offer-1', status: 'ACCEPTED')],
      ),
    ],
  );

  @override
  Future<ChatTimelinePage?> cachedTimeline(String conversationId) async =>
      const ChatTimelinePage(items: []);

  @override
  Future<ChatTimelinePage> timeline(
    String conversationId, {
    String? cursor,
  }) async {
    await release.future;
    return const ChatTimelinePage(items: []);
  }
}
