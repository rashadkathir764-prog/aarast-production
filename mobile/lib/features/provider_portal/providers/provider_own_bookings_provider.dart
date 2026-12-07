import 'package:flutter/foundation.dart';

import '../../../core/diagnostics/app_logger.dart' show appDebugNote;
import '../../../core/l10n/aarast_text.dart';
import '../../../core/network/api_client.dart';
import '../../../core/session/session_scoped_change_notifier.dart';
import '../data/provider_own_bookings.dart';

/// D189: his bookings taken outside Aarast, their payments and the header
/// of his receipts. The calendar reads [onDay] beside Aarast's bookings.
class ProviderOwnBookingsProvider extends ChangeNotifier
    with SessionScopedNotifier {
  ProviderOwnBookingsProvider(this._api);

  final ProviderOwnBookingsApi _api;

  List<ProviderOwnBooking> _bookings = const [];
  ProviderReceiptProfile? _receipt;
  bool _isSubmitting = false;
  String? _errorMessage;

  List<ProviderOwnBooking> get bookings => _bookings;
  ProviderReceiptProfile? get receipt => _receipt;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  /// His bookings on [day], in the order he took them.
  List<ProviderOwnBooking> onDay(DateTime day) => [
    for (final booking in _bookings)
      if (booking.eventDate.year == day.year &&
          booking.eventDate.month == day.month &&
          booking.eventDate.day == day.day)
        booking,
  ];

  ProviderOwnBooking? byId(String id) {
    for (final booking in _bookings) {
      if (booking.id == id) return booking;
    }
    return null;
  }

  /// The oldest month read so far; a later read never reads less.
  DateTime? _since;

  /// Reads his bookings, from [since] when an older month is asked (his
  /// ledger paging back); a failure keeps what the phone showed.
  Future<void> load({DateTime? since}) async {
    final start = [
      ownBookingsDefaultSince(),
      ?_since,
      ?since,
    ].reduce((a, b) => a.isBefore(b) ? a : b);
    try {
      _bookings = await _api.list(since: start);
      _since = start;
      notifyListeners();
    } on Object catch (error) {
      appDebugNote('Own bookings not loaded: $error');
    }
  }

  Future<void> loadReceipt() async {
    try {
      _receipt = await _api.receiptProfile();
      notifyListeners();
    } on Object catch (error) {
      appDebugNote('Receipt profile not loaded: $error');
    }
  }

  Future<ProviderOwnBooking?> create(ProviderOwnBookingDraft draft) =>
      _write(() => _api.create(draft, reason: aarastText.ownNeedsNet));

  Future<ProviderOwnBooking?> update(
    String id,
    ProviderOwnBookingDraft draft,
  ) => _write(() => _api.update(id, draft, reason: aarastText.ownNeedsNet));

  Future<ProviderOwnBooking?> addPayment(
    String id, {
    required int amount,
    required DateTime paidOn,
  }) => _write(
    () => _api.addPayment(
      id,
      amount: amount,
      paidOn: paidOn,
      reason: aarastText.ownNeedsNet,
    ),
  );

  Future<ProviderOwnBooking?> removePayment(String id, String paymentId) =>
      _write(
        () => _api.removePayment(id, paymentId, reason: aarastText.ownNeedsNet),
      );

  Future<bool> cancel(String id) async {
    final done = await _run(() async {
      await _api.cancel(id, reason: aarastText.ownNeedsNet);
      _bookings = [
        for (final booking in _bookings)
          if (booking.id != id) booking,
      ];
    });
    return done;
  }

  Future<bool> saveReceipt(ProviderReceiptProfile profile) => _run(() async {
    _receipt = await _api.saveReceiptProfile(
      profile,
      reason: aarastText.ownNeedsNet,
    );
  });

  Future<ProviderOwnBooking?> _write(
    Future<ProviderOwnBooking> Function() send,
  ) async {
    ProviderOwnBooking? saved;
    await _run(() async {
      final booking = await send();
      saved = booking;
      _bookings = [
        for (final kept in _bookings)
          if (kept.id != booking.id) kept,
        booking,
      ]..sort((a, b) => a.eventDate.compareTo(b.eventDate));
    });
    return saved;
  }

  Future<bool> _run(Future<void> Function() action) async {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on ApiException catch (error) {
      _errorMessage = ownBookingErrorMessage(error);
      return false;
    } on Object catch (error) {
      appDebugNote('Own booking write failed: $error');
      _errorMessage = aarastText.ownSaveFailed;
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}

/// The server's refusals of his own bookings, in his words.
String ownBookingErrorMessage(ApiException error) {
  if (error.isNetworkFailure) return aarastText.ownOffline;
  return switch (error.serverCode) {
    'OWN_BOOKING_DAY_CLOSED' => aarastText.ownErrorDayClosed,
    'OWN_BOOKING_DAY_FULL' => aarastText.ownErrorDayFull,
    'OWN_BOOKING_PAID_OVER_PRICE' => aarastText.ownErrorOverPrice,
    'RECEIPT_NUMBERING_STARTED' => aarastText.ownErrorNumbering,
    'PROVIDER_NOT_ACTIVE' => aarastText.ownErrorNotActive,
    _ => aarastText.ownSaveFailed,
  };
}
