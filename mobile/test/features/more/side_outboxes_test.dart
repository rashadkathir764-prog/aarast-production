import 'dart:convert';

import 'package:aarast_mobile/core/offline/side_outboxes.dart';
import 'package:aarast_mobile/features/chat/data/chat_outbox.dart';
import 'package:aarast_mobile/features/more/widgets/logout_sheet.dart';
import 'package:aarast_mobile/features/provider_portal/data/provider_offer_queue.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/memory_sensitive_value_vault.dart';

// RA-MO-101: chat messages and offers waiting on the phone stayed after a
// sign-out the person chose, went out at the next sign-in, and «الخروج»
// did not name them. MOB-05: they were kept in plain preferences, words
// and prices readable from the app's files.

ChatOutboxMessage _message(String localId, String body) => ChatOutboxMessage(
  localId: localId,
  conversationId: 'c1',
  body: body,
  clientRequestId: 'r-$localId',
  createdAt: DateTime.utc(2026, 11, 13),
);

Future<({SharedPreferences preferences, MemorySensitiveValueVault vault})>
_phone([Map<String, Object> plain = const {}]) async {
  SharedPreferences.setMockInitialValues(plain);
  return (
    preferences: await SharedPreferences.getInstance(),
    vault: MemorySensitiveValueVault(),
  );
}

void main() {
  tearDown(SideOutboxes.reset);

  test('a chosen sign-out takes the waiting messages and offers', () async {
    final phone = await _phone();
    final chat = await ChatOutbox.open(phone.vault, phone.preferences);
    final offers = await ProviderOfferQueue.open(
      phone.vault,
      phone.preferences,
    );
    await chat.write('user-1', [_message('m1', 'السلام عليكم')]);
    expect(chat.countAll(), 1);

    await chat.clearAll();
    await offers.clearAll();

    expect(chat.read('user-1'), isEmpty);
    expect(chat.countAll(), 0);
    expect(phone.vault.values, isEmpty);
    // A new start finds nothing either.
    expect(
      (await ChatOutbox.open(phone.vault, phone.preferences)).read('user-1'),
      isEmpty,
    );
  });

  test('MOB-05: a waiting message is sealed, never in plain preferences, '
      'and is read back at the next start', () async {
    final phone = await _phone();
    final chat = await ChatOutbox.open(phone.vault, phone.preferences);
    await chat.write('user-1', [_message('m1', 'موعدنا الخميس')]);

    expect(phone.vault.values[ChatOutbox.vaultKey], contains('موعدنا الخميس'));
    expect(
      phone.preferences.getKeys().where((key) => key.startsWith('aarast_')),
      isEmpty,
    );
    final reopened = await ChatOutbox.open(phone.vault, phone.preferences);
    expect(reopened.read('user-1').single.body, 'موعدنا الخميس');
  });

  test('MOB-05: what an older version left in plain preferences is sealed '
      'at the first start and removed from them', () async {
    final phone = await _phone({
      '${ChatOutbox.legacyPrefix}user-1': jsonEncode([
        _message('m1', 'نأكد العدد').toJson(),
      ]),
      '${ProviderOfferQueue.legacyPrefix}provider-1': jsonEncode([
        {
          'quoteRequestId': 'quote-1',
          'message': 'العرض',
          'amount': '250000',
          'currency': 'YER',
          'queuedAt': '2026-11-13T00:00:00.000Z',
        },
      ]),
    });

    final chat = await ChatOutbox.open(phone.vault, phone.preferences);
    final offers = await ProviderOfferQueue.open(
      phone.vault,
      phone.preferences,
    );

    expect(chat.read('user-1').single.body, 'نأكد العدد');
    expect(offers.read('provider-1').single.amount, '250000');
    expect(phone.preferences.getKeys(), isEmpty);
    expect(phone.vault.values[ProviderOfferQueue.vaultKey], contains('250000'));
  });

  test('MOB-05: a secure store that cannot be read keeps the plain copies '
      'for a later start, and the waiting writes still work', () async {
    final phone = await _phone({
      '${ChatOutbox.legacyPrefix}user-1': jsonEncode([
        _message('m1', 'نأكد العدد').toJson(),
      ]),
    });
    phone.vault.broken = true;

    final chat = await ChatOutbox.open(phone.vault, phone.preferences);

    expect(chat.read('user-1').single.body, 'نأكد العدد');
    expect(
      phone.preferences.getString('${ChatOutbox.legacyPrefix}user-1'),
      isNotNull,
    );
    // A new message still waits, in memory, and nothing throws.
    await chat.write('user-1', [
      ...chat.read('user-1'),
      _message('m2', 'وصلنا'),
    ]);
    expect(chat.countAll(), 2);
  });

  testWidgets('«الخروج» names a waiting message', (tester) async {
    final phone = await _phone();
    final chat = (await tester.runAsync(
      () => ChatOutbox.open(phone.vault, phone.preferences),
    ))!;
    await tester.runAsync(
      () => chat.write('user-1', [_message('m1', 'السلام عليكم')]),
    );
    SideOutboxes.register(chat.countAll);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: LogoutSheet(sync: null)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('account-logout-unsent')), findsOneWidget);
    expect(find.textContaining('تغيير واحد'), findsOneWidget);
  });
}
