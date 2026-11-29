import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/sealed_queue_store.dart';
import '../../../core/storage/sensitive_value_vault.dart';
import '../../../core/utils/app_clock.dart';

/// G38: a text message written with no network, kept on this phone until it
/// reaches the server. Each keeps the request id it was first sent with, so
/// a message whose answer was lost is never doubled (the server replays the
/// first answer for the same `X-Client-Request-Id`).
class ChatOutboxMessage {
  const ChatOutboxMessage({
    required this.localId,
    required this.conversationId,
    required this.body,
    required this.clientRequestId,
    required this.createdAt,
    this.refusedReason,
  });

  factory ChatOutboxMessage.fromJson(Map<String, dynamic> json) =>
      ChatOutboxMessage(
        localId: json['localId'].toString(),
        conversationId: json['conversationId'].toString(),
        body: json['body'].toString(),
        clientRequestId: json['clientRequestId'].toString(),
        createdAt:
            DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? appNow(),
        refusedReason: json['refusedReason']?.toString(),
      );

  final String localId;
  final String conversationId;
  final String body;
  final String clientRequestId;
  final DateTime createdAt;

  /// RA-BE-95: the server refused this message for good (the chat was
  /// closed or blocked, the provider stopped) after it waited on the phone.
  /// It is not sent again; its words go back to the chat's box, with this
  /// reason, the next time the chat opens, as a refused message typed online
  /// stays in the box.
  final String? refusedReason;

  bool get isRefused => refusedReason != null;

  ChatOutboxMessage refused(String reason) => ChatOutboxMessage(
    localId: localId,
    conversationId: conversationId,
    body: body,
    clientRequestId: clientRequestId,
    createdAt: createdAt,
    refusedReason: reason,
  );

  Map<String, dynamic> toJson() => {
    'localId': localId,
    'conversationId': conversationId,
    'body': body,
    'clientRequestId': clientRequestId,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'refusedReason': ?refusedReason,
  };
}

/// The waiting messages of each account, in the order written, kept in the
/// phone's secure store (MOB-05: they were in plain preferences).
class ChatOutbox {
  const ChatOutbox(this._store);

  final SealedQueueStore _store;

  static const vaultKey = 'aarast_chat_outbox';

  /// Where an older version kept them, one plain key per account.
  static const legacyPrefix = 'aarast_chat_outbox:';

  static Future<ChatOutbox> open(
    SensitiveValueVault vault,
    SharedPreferences preferences,
  ) async => ChatOutbox(
    await SealedQueueStore.open(
      vault: vault,
      vaultKey: vaultKey,
      legacyPreferences: preferences,
      legacyPrefix: legacyPrefix,
    ),
  );

  /// RA-MO-101: a sign-out the person chose takes every waiting message
  /// off the phone, as it takes the rest of the account's data; they stayed
  /// and went out at the next sign-in.
  Future<void> clearAll() => _store.clearAll();

  /// How many messages wait on this phone, for the sign-out's warning.
  int countAll() => _store.countAll();

  List<ChatOutboxMessage> read(String userId) => [
    for (final item in _store.read(userId)) ChatOutboxMessage.fromJson(item),
  ];

  Future<void> write(String userId, List<ChatOutboxMessage> messages) =>
      _store.write(userId, [for (final message in messages) message.toJson()]);
}
