import '../../../core/network/api_client.dart';
import '../../../core/offline/offline_contract.dart';
import '../../../core/offline/offline_sync_service.dart';
import '../../../core/utils/currency_label.dart';
import '../../../core/utils/plan_day.dart';

/// D189: when in the day his own booking takes place.
enum ProviderOwnPeriod { morning, afternoon, evening }

/// D189: what the client celebrates.
enum ProviderOwnOccasion { wedding, milka, engagement, other }

ProviderOwnPeriod? _periodOf(Object? raw) => switch (raw) {
  'MORNING' => ProviderOwnPeriod.morning,
  'AFTERNOON' => ProviderOwnPeriod.afternoon,
  'EVENING' => ProviderOwnPeriod.evening,
  _ => null,
};

String providerOwnPeriodCode(ProviderOwnPeriod period) => switch (period) {
  ProviderOwnPeriod.morning => 'MORNING',
  ProviderOwnPeriod.afternoon => 'AFTERNOON',
  ProviderOwnPeriod.evening => 'EVENING',
};

ProviderOwnOccasion _occasionOf(Object? raw) => switch (raw) {
  'MILKA' => ProviderOwnOccasion.milka,
  'ENGAGEMENT' => ProviderOwnOccasion.engagement,
  'OTHER' => ProviderOwnOccasion.other,
  _ => ProviderOwnOccasion.wedding,
};

String providerOwnOccasionCode(ProviderOwnOccasion occasion) =>
    switch (occasion) {
      ProviderOwnOccasion.wedding => 'WEDDING',
      ProviderOwnOccasion.milka => 'MILKA',
      ProviderOwnOccasion.engagement => 'ENGAGEMENT',
      ProviderOwnOccasion.other => 'OTHER',
    };

/// D195 (3): a booking's currency as the server names it; rials for a row
/// written before bookings had one.
String _currencyOf(Object? raw) {
  final code = raw?.toString().trim().toUpperCase() ?? '';
  return code.isEmpty ? defaultCurrencyCode : code;
}

int? _wholeOf(Object? raw) => switch (raw) {
  num value => value.round(),
  String value => num.tryParse(value)?.round(),
  _ => null,
};

/// Where his bookings are read from: his whole record. A wedding he took
/// years ago, with its receipts and the money still owed on it, stays his
/// (D189: no year limit). The server reads from today without it.
final DateTime ownBookingsRecordStart = DateTime(2000);

String _dayParam(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// A receipt as it was issued: his header, the client and the booking's
/// figures that day. It never changes after, whatever he edits later.
class ProviderOwnReceiptCopy {
  const ProviderOwnReceiptCopy({
    required this.clientName,
    required this.eventDate,
    required this.currency,
    this.businessName,
    this.phone,
    this.address,
    this.registration,
    this.footer,
    this.clientPhone,
    this.occasion = ProviderOwnOccasion.wedding,
    this.price,
    this.remainingAfter,
  });

  static ProviderOwnReceiptCopy? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    String? text(String key) {
      final value = json[key]?.toString().trim();
      return value == null || value.isEmpty ? null : value;
    }

    final eventDate = planDayFromJson(json['eventDate']);
    if (eventDate == null) return null;
    return ProviderOwnReceiptCopy(
      businessName: text('businessName'),
      phone: text('phone'),
      address: text('address'),
      registration: text('registration'),
      footer: text('footer'),
      clientName: text('clientName') ?? '',
      clientPhone: text('clientPhone'),
      occasion: _occasionOf(json['occasion']),
      eventDate: eventDate,
      price: _wholeOf(json['price']),
      remainingAfter: _wholeOf(json['remainingAfter']),
      currency: _currencyOf(json['currency']),
    );
  }

  final String? businessName;
  final String? phone;
  final String? address;
  final String? registration;
  final String? footer;
  final String clientName;
  final String? clientPhone;
  final ProviderOwnOccasion occasion;
  final DateTime eventDate;
  final int? price;

  /// What was left of the price once this payment was in; null without one.
  final int? remainingAfter;
  final String currency;
}

/// One payment he received on his own booking, with its receipt number.
class ProviderOwnPayment {
  const ProviderOwnPayment({
    required this.id,
    required this.amount,
    required this.paidOn,
    required this.receiptNo,
    this.currency = defaultCurrencyCode,
    this.receipt,
    this.deletedAt,
  });

  factory ProviderOwnPayment.fromJson(Map<String, dynamic> json) =>
      ProviderOwnPayment(
        id: json['id']?.toString() ?? '',
        amount: _wholeOf(json['amount']) ?? 0,
        paidOn: planDayFromJson(json['paidOn']) ?? DateTime(1970),
        receiptNo: _wholeOf(json['receiptNo']) ?? 0,
        currency: _currencyOf(json['currency']),
        receipt: ProviderOwnReceiptCopy.fromJson(json['receipt']),
        deletedAt: DateTime.tryParse(json['deletedAt']?.toString() ?? ''),
      );

  final String id;
  final int amount;
  final DateTime paidOn;
  final int receiptNo;

  /// The currency the money came in, kept even if the booking's changes.
  final String currency;

  /// The receipt as issued; null for one issued before receipts were kept.
  final ProviderOwnReceiptCopy? receipt;

  /// When he removed it; its number stays used and is never given again.
  final DateTime? deletedAt;
}

/// D189: a booking he took outside Aarast, kept in his calendar. Only he
/// reads it; couples see the day as taken, never the client.
class ProviderOwnBooking {
  const ProviderOwnBooking({
    required this.id,
    required this.eventDate,
    required this.clientName,
    this.period,
    this.startTime,
    this.occasion = ProviderOwnOccasion.wedding,
    this.clientPhone,
    this.price,
    this.currency = defaultCurrencyCode,
    this.received = 0,
    this.nextDueAmount,
    this.nextDueDate,
    this.note,
    this.payments = const [],
    this.deletedPayments = const [],
    this.cancelledAt,
  });

  factory ProviderOwnBooking.fromJson(Map<String, dynamic> json) {
    List<ProviderOwnPayment> paymentsOf(Object? raw) => [
      if (raw is List)
        for (final item in raw)
          if (item is Map)
            ProviderOwnPayment.fromJson(Map<String, dynamic>.from(item)),
    ];
    return ProviderOwnBooking(
      id: json['id']?.toString() ?? '',
      eventDate: planDayFromJson(json['eventDate']) ?? DateTime(1970),
      period: _periodOf(json['period']),
      startTime: (json['startTime'] as String?)?.trim(),
      occasion: _occasionOf(json['occasion']),
      clientName: json['clientName']?.toString().trim() ?? '',
      clientPhone: (json['clientPhone'] as String?)?.trim(),
      price: _wholeOf(json['price']),
      currency: _currencyOf(json['currency']),
      received: _wholeOf(json['received']) ?? 0,
      nextDueAmount: _wholeOf(json['nextDueAmount']),
      nextDueDate: planDayFromJson(json['nextDueDate']),
      note: (json['note'] as String?)?.trim(),
      payments: paymentsOf(json['payments']),
      deletedPayments: paymentsOf(json['deletedPayments']),
      cancelledAt: DateTime.tryParse(json['cancelledAt']?.toString() ?? ''),
    );
  }

  final String id;
  final DateTime eventDate;
  final ProviderOwnPeriod? period;

  /// «HH:mm», 24 hours, when he wrote an hour.
  final String? startTime;
  final ProviderOwnOccasion occasion;
  final String clientName;
  final String? clientPhone;
  final int? price;

  /// D195 (3): the currency he picked («YER», «SAR», «USD»); every amount
  /// on the booking and its payments is in it.
  final String currency;
  final int received;
  final int? nextDueAmount;
  final DateTime? nextDueDate;
  final String? note;
  final List<ProviderOwnPayment> payments;

  /// The payments he removed; their receipts stay readable and their
  /// numbers are never given again.
  final List<ProviderOwnPayment> deletedPayments;

  /// When he cancelled it; it stays on his record with its receipts.
  final DateTime? cancelledAt;

  bool get isCancelled => cancelledAt != null;

  /// What is left of the agreed price; null without a price. A cancelled
  /// booking owes nothing more.
  int? get remaining {
    final agreed = price;
    if (agreed == null) return null;
    if (isCancelled) return 0;
    final left = agreed - received;
    return left < 0 ? 0 : left;
  }
}

/// What he writes for a new booking or a change of one.
class ProviderOwnBookingDraft {
  const ProviderOwnBookingDraft({
    required this.eventDate,
    required this.clientName,
    this.period,
    this.startTime,
    this.occasion = ProviderOwnOccasion.wedding,
    this.clientPhone,
    this.price,
    this.currency = defaultCurrencyCode,
    this.deposit,
    this.depositPaidOn,
    this.nextDueAmount,
    this.nextDueDate,
    this.note,
  });

  final DateTime eventDate;
  final String clientName;
  final ProviderOwnPeriod? period;
  final String? startTime;
  final ProviderOwnOccasion occasion;
  final String? clientPhone;
  final int? price;

  /// D195 (3): the booking's currency; the server refuses a change of it
  /// once a payment is recorded.
  final String currency;

  /// What he received when the booking was made (only on a new booking).
  final int? deposit;

  /// D189 (11): the day the deposit came in; the server's today without it.
  final DateTime? depositPaidOn;
  final int? nextDueAmount;
  final DateTime? nextDueDate;
  final String? note;

  Map<String, dynamic> toJson({required bool create}) {
    String? clean(String? value) =>
        value == null || value.trim().isEmpty ? null : value.trim();
    return {
      'eventDate': _dayParam(eventDate),
      'clientName': clientName.trim(),
      'occasion': providerOwnOccasionCode(occasion),
      'period': period == null ? null : providerOwnPeriodCode(period!),
      'startTime': clean(startTime),
      'clientPhone': clean(clientPhone),
      'price': price,
      'currency': currency,
      'nextDueAmount': nextDueAmount,
      'nextDueDate': nextDueDate == null ? null : _dayParam(nextDueDate!),
      'note': clean(note),
      if (create && deposit != null && deposit! > 0) 'deposit': deposit,
      if (create && deposit != null && deposit! > 0 && depositPaidOn != null)
        'depositPaidOn': _dayParam(depositPaidOn!),
    }..removeWhere((key, value) => create && value == null);
  }
}

/// D189: what heads his receipts.
class ProviderReceiptProfile {
  const ProviderReceiptProfile({
    this.businessName,
    this.phone,
    this.address,
    this.registration,
    this.footer,
    this.firstReceiptNo = 1,
    this.nextReceiptNo = 1,
  });

  factory ProviderReceiptProfile.fromJson(Map<String, dynamic> json) {
    String? text(String key) {
      final value = json[key]?.toString().trim();
      return value == null || value.isEmpty ? null : value;
    }

    return ProviderReceiptProfile(
      businessName: text('businessName'),
      phone: text('phone'),
      address: text('address'),
      registration: text('registration'),
      footer: text('footer'),
      firstReceiptNo: _wholeOf(json['firstReceiptNo']) ?? 1,
      nextReceiptNo: _wholeOf(json['nextReceiptNo']) ?? 1,
    );
  }

  final String? businessName;
  final String? phone;
  final String? address;
  final String? registration;
  final String? footer;
  final int firstReceiptNo;
  final int nextReceiptNo;

  /// Receipt numbering can still start elsewhere: none was issued.
  bool get numberingOpen => nextReceiptNo == firstReceiptNo;

  Map<String, dynamic> toJson() => {
    'businessName': businessName,
    'phone': phone,
    'address': address,
    'registration': registration,
    'footer': footer,
    'firstReceiptNo': firstReceiptNo,
  };
}

/// D189, D85: his own bookings and receipt header are the phone's copy when
/// the server is out of reach. Writing them needs the server: the receipt
/// number and the day's lock for couples are decided there.
class ProviderOwnBookingsApi {
  ProviderOwnBookingsApi(ApiClient apiClient, {OfflineSyncService? offline})
    : _reads = OfflineReads(apiClient, offline),
      _writes = OfflineWrites(apiClient, offline);

  final OfflineReads _reads;
  final OfflineWrites _writes;

  static const _base = '/api/v1/provider/me/own-bookings';
  static const _receipt = '/api/v1/provider/me/receipt-profile';

  /// His whole record, cancelled bookings too: a wedding that passed with
  /// money still owed stays in his ledger and his home, and a cancelled one
  /// keeps its receipts.
  Future<List<ProviderOwnBooking>> list() async {
    final rows = await _reads.blobList(
      '$_base?from=${_dayParam(ownBookingsRecordStart)}&cancelled=include',
      metaKey: 'provider-me:own-bookings',
    );
    return [for (final row in rows) ProviderOwnBooking.fromJson(row)];
  }

  Future<ProviderOwnBooking> create(
    ProviderOwnBookingDraft draft, {
    required String reason,
    String? clientRequestId,
  }) async => ProviderOwnBooking.fromJson(
    await _writes.serverOnly(
      reason: reason,
      method: 'POST',
      path: _base,
      body: draft.toJson(create: true),
      clientRequestId: clientRequestId,
    ),
  );

  Future<ProviderOwnBooking> update(
    String id,
    ProviderOwnBookingDraft draft, {
    required String reason,
    String? clientRequestId,
  }) async => ProviderOwnBooking.fromJson(
    await _writes.serverOnly(
      reason: reason,
      method: 'PATCH',
      path: '$_base/$id',
      body: draft.toJson(create: false),
      clientRequestId: clientRequestId,
    ),
  );

  Future<ProviderOwnBooking> cancel(
    String id, {
    required String reason,
    String? clientRequestId,
  }) async => ProviderOwnBooking.fromJson(
    await _writes.serverOnly(
      reason: reason,
      method: 'POST',
      path: '$_base/$id/cancel',
      clientRequestId: clientRequestId,
    ),
  );

  Future<ProviderOwnBooking> addPayment(
    String id, {
    required int amount,
    required DateTime paidOn,
    required String reason,
    String? clientRequestId,
  }) async => ProviderOwnBooking.fromJson(
    await _writes.serverOnly(
      reason: reason,
      method: 'POST',
      path: '$_base/$id/payments',
      body: {'amount': amount, 'paidOn': _dayParam(paidOn)},
      clientRequestId: clientRequestId,
    ),
  );

  Future<ProviderOwnBooking> removePayment(
    String id,
    String paymentId, {
    required String reason,
    String? clientRequestId,
  }) async => ProviderOwnBooking.fromJson(
    await _writes.serverOnly(
      reason: reason,
      method: 'DELETE',
      path: '$_base/$id/payments/$paymentId',
      clientRequestId: clientRequestId,
    ),
  );

  Future<ProviderReceiptProfile> receiptProfile() async =>
      ProviderReceiptProfile.fromJson(
        await _reads.blob(_receipt, metaKey: 'provider-me:receipt-profile'),
      );

  Future<ProviderReceiptProfile> saveReceiptProfile(
    ProviderReceiptProfile profile, {
    required String reason,
  }) async => ProviderReceiptProfile.fromJson(
    await _writes.serverOnly(
      reason: reason,
      method: 'PUT',
      path: _receipt,
      body: profile.toJson(),
    ),
  );
}
