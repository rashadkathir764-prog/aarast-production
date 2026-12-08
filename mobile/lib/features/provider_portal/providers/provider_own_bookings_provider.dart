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

  /// His whole record: live bookings and cancelled ones.
  List<ProviderOwnBooking> _record = const [];
  ProviderReceiptProfile? _receipt;
  bool _isSubmitting = false;
  String? _errorMessage;
  bool _loaded = false;
  String? _loadError;
  bool _receiptLoadFailed = false;

  /// The bookings that hold their day: cancelled ones left out.
  List<ProviderOwnBooking> get bookings => [
    for (final booking in _record)
      if (!booking.isCancelled) booking,
  ];

  /// Everything he recorded, cancelled bookings too: the money received on
  /// a cancelled booking is still money he received.
  List<ProviderOwnBooking> get record => _record;
  ProviderReceiptProfile? get receipt => _receipt;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  /// Whether his bookings were read at least once.
  bool get hasLoaded => _loaded;

  /// Why the last read failed, in his words; null after a good read. A
  /// failure never reads as «no booking».
  String? get loadError => _loadError;

  /// The header of his receipts could not be read: nothing may be written
  /// over it from an empty form.
  bool get receiptLoadFailed => _receiptLoadFailed;

  /// His bookings on [day], in the order he took them.
  List<ProviderOwnBooking> onDay(DateTime day) => [
    for (final booking in bookings)
      if (booking.eventDate.year == day.year &&
          booking.eventDate.month == day.month &&
          booking.eventDate.day == day.day)
        booking,
  ];

  ProviderOwnBooking? byId(String id) {
    for (final booking in _record) {
      if (booking.id == id) return booking;
    }
    return null;
  }

  /// Reads his whole record. A failure keeps what the phone showed and
  /// says so through [loadError].
  Future<void> load() async {
    try {
      _record = await _api.list();
      _loaded = true;
      _loadError = null;
    } on ApiException catch (error) {
      _loadError = ownLoadErrorMessage(error);
    } on Object catch (error) {
      appDebugNote('Own bookings not loaded: $error');
      _loadError = aarastText.ownLoadFailed;
    }
    notifyListeners();
  }

  Future<void> loadReceipt() async {
    try {
      _receipt = await _api.receiptProfile();
      _receiptLoadFailed = false;
    } on Object catch (error) {
      appDebugNote('Receipt profile not loaded: $error');
      _receiptLoadFailed = true;
    }
    notifyListeners();
  }

  // D189 (6): every write carries the [requestId] of the form or sheet it
  // came from, so a resend after a dropped connection is answered with the
  // first answer, never a second booking or receipt.

  Future<ProviderOwnBooking?> create(
    ProviderOwnBookingDraft draft, {
    String? requestId,
  }) => _write(
    () => _api.create(
      draft,
      reason: aarastText.ownNeedsNet,
      clientRequestId: requestId,
    ),
  );

  Future<ProviderOwnBooking?> update(
    String id,
    ProviderOwnBookingDraft draft, {
    String? requestId,
  }) => _write(
    () => _api.update(
      id,
      draft,
      reason: aarastText.ownNeedsNet,
      clientRequestId: requestId,
    ),
  );

  Future<ProviderOwnBooking?> addPayment(
    String id, {
    required int amount,
    required DateTime paidOn,
    String? requestId,
  }) => _write(
    () => _api.addPayment(
      id,
      amount: amount,
      paidOn: paidOn,
      reason: aarastText.ownNeedsNet,
      clientRequestId: requestId,
    ),
  );

  Future<ProviderOwnBooking?> removePayment(
    String id,
    String paymentId, {
    String? requestId,
  }) => _write(
    () => _api.removePayment(
      id,
      paymentId,
      reason: aarastText.ownNeedsNet,
      clientRequestId: requestId,
    ),
  );

  /// Cancels it: it leaves the calendar and stays on his record.
  Future<bool> cancel(String id, {String? requestId}) async =>
      await _write(
        () => _api.cancel(
          id,
          reason: aarastText.ownNeedsNet,
          clientRequestId: requestId,
        ),
      ) !=
      null;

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
      _record = [
        for (final kept in _record)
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

/// Why his bookings could not be read, in his words.
String ownLoadErrorMessage(ApiException error) => error.isNetworkFailure
    ? aarastText.ownLoadOffline
    : aarastText.ownLoadFailed;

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
