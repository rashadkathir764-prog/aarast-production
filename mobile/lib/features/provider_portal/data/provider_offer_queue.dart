import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/sealed_queue_store.dart';
import '../../../core/storage/sensitive_value_vault.dart';
import '../../../core/utils/app_clock.dart';
import '../../marketplace/marketplace_api.dart' show QuoteOfferLine;

/// An offer he sent with no network (p43), kept on this phone until it
/// reaches the server. Replaying it is safe: the server keeps one live
/// (not withdrawn) offer per request and answers a second create with 409
/// `QUOTE_OFFER_ALREADY_EXISTS` (F6), so an offer that did arrive is never
/// doubled.
class ProviderQueuedOffer {
  const ProviderQueuedOffer({
    required this.quoteRequestId,
    required this.message,
    required this.amount,
    required this.currency,
    required this.queuedAt,
    this.title,
    this.validUntil,
    this.lines,
    this.deliveryDays,
  });

  factory ProviderQueuedOffer.fromJson(Map<String, dynamic> json) =>
      ProviderQueuedOffer(
        quoteRequestId: json['quoteRequestId'].toString(),
        message: json['message'].toString(),
        amount: json['amount'].toString(),
        currency: json['currency'].toString(),
        title: json['title']?.toString(),
        validUntil: DateTime.tryParse(json['validUntil']?.toString() ?? ''),
        lines: json['lines'] is List
            ? [
                for (final line in json['lines'] as List)
                  if (line is Map)
                    QuoteOfferLine.fromJson(Map<String, dynamic>.from(line)),
              ]
            : null,
        deliveryDays: json['deliveryDays'] is num
            ? (json['deliveryDays'] as num).toInt()
            : null,
        queuedAt:
            DateTime.tryParse(json['queuedAt']?.toString() ?? '') ?? appNow(),
      );

  final String quoteRequestId;
  final String message;
  final String amount;
  final String currency;
  final String? title;
  final DateTime? validUntil;

  /// B-07: what the price covers, and the delivery days.
  final List<QuoteOfferLine>? lines;
  final int? deliveryDays;
  final DateTime queuedAt;

  Map<String, dynamic> toJson() => {
    'quoteRequestId': quoteRequestId,
    'message': message,
    'amount': amount,
    'currency': currency,
    'title': ?title,
    'validUntil': ?validUntil?.toUtc().toIso8601String(),
    if (lines != null) 'lines': [for (final line in lines!) line.toJson()],
    'deliveryDays': ?deliveryDays,
    'queuedAt': queuedAt.toUtc().toIso8601String(),
  };
}

/// Why an offer kept on the phone was not sent when the network came back.
enum ProviderOfferDropReason {
  /// The request is no longer in his list.
  requestGone,

  /// The request already holds a live offer of his.
  alreadyAnswered,

  /// Its seven days ended before the network came back (B-04).
  expired,

  /// The customer cancelled it.
  cancelled,

  /// He declined it (from another phone).
  declined,

  /// It no longer waits for his answer for another reason.
  closed,

  /// The server refused the offer; [ProviderDroppedOffer.serverMessage].
  refused,
}

/// An offer kept on the phone that will not be sent, told to him once in
/// clear words (never dropped silently).
class ProviderDroppedOffer {
  const ProviderDroppedOffer({
    required this.quoteRequestId,
    required this.reason,
    this.serverMessage,
  });

  final String quoteRequestId;
  final ProviderOfferDropReason reason;
  final String? serverMessage;
}

/// The offers waiting on this phone, per provider, kept in the phone's
/// secure store (MOB-05: their prices were in plain preferences). Only
/// offers wait: every other write needs the server's answer at once (B-34).
class ProviderOfferQueue {
  const ProviderOfferQueue(this._store);

  final SealedQueueStore _store;

  static const vaultKey = 'aarast_provider_offer_queue';

  /// Where an older version kept them, one plain key per provider.
  static const legacyPrefix = 'aarast_provider_offer_queue:';

  static Future<ProviderOfferQueue> open(
    SensitiveValueVault vault,
    SharedPreferences preferences,
  ) async => ProviderOfferQueue(
    await SealedQueueStore.open(
      vault: vault,
      vaultKey: vaultKey,
      legacyPreferences: preferences,
      legacyPrefix: legacyPrefix,
    ),
  );

  /// RA-MO-101: a sign-out the person chose takes the waiting offers off
  /// the phone with the rest of the account's data.
  Future<void> clearAll() => _store.clearAll();

  /// How many offers wait on this phone, for the sign-out's warning.
  int countAll() => _store.countAll();

  List<ProviderQueuedOffer> read(String providerId) => [
    for (final item in _store.read(providerId))
      ProviderQueuedOffer.fromJson(item),
  ];

  Future<void> write(String providerId, List<ProviderQueuedOffer> offers) =>
      _store.write(providerId, [for (final offer in offers) offer.toJson()]);
}
