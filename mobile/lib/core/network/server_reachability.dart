import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../utils/app_clock.dart';

/// D84: why the server could not be reached, measured from the failure
/// itself, never assumed. «بدون نت» is claimed only when the phone's own
/// network refused the connection; a slow or down server says so.
enum ReachabilityCause {
  /// The phone has no route to the internet (network unreachable).
  noNetwork,

  /// The server's name could not be resolved on this network.
  dns,

  /// The secure connection did not complete (certificate or handshake).
  tls,

  /// The server refused the connection (nothing listening, or blocked).
  refused,

  /// The server did not answer in time.
  timeout,

  /// The connection broke before the answer arrived.
  interrupted,

  /// The server answered with its own error (5xx).
  serverError,

  /// A transport failure of a kind not recognised here.
  unknown,
}

/// One failure to reach the server: its cause, when, on which path, and
/// the raw detail for the connection report.
class ReachabilityFailure {
  const ReachabilityFailure({
    required this.cause,
    required this.at,
    this.path,
    this.detail,
  });

  final ReachabilityCause cause;
  final DateTime at;
  final String? path;
  final String? detail;
}

/// The cause of a transport failure, or null when the server answered
/// (any HTTP status) or the request was cancelled by the app itself.
ReachabilityCause? classifyTransportFailure(DioException error) {
  if (error.response != null) return null;
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return ReachabilityCause.timeout;
    case DioExceptionType.badCertificate:
      return ReachabilityCause.tls;
    case DioExceptionType.cancel:
    case DioExceptionType.badResponse:
    case DioExceptionType.transformTimeout:
      return null;
    case DioExceptionType.connectionError:
    case DioExceptionType.unknown:
      return _classifyError(error.error) ??
          (error.type == DioExceptionType.connectionError
              ? ReachabilityCause.unknown
              : null);
  }
}

ReachabilityCause? _classifyError(Object? error) {
  if (error == null) return null;
  if (error is HandshakeException ||
      error is TlsException ||
      error is CertificateException) {
    return ReachabilityCause.tls;
  }
  if (error is SocketException) {
    final code = error.osError?.errorCode;
    final text = '${error.message} ${error.osError?.message ?? ''}'
        .toLowerCase();
    if (text.contains('failed host lookup') ||
        text.contains('no address associated') ||
        text.contains('name or service not known') ||
        text.contains('nodename nor servname')) {
      return ReachabilityCause.dns;
    }
    if (const {101, 113, 50, 51, 64, 65}.contains(code) ||
        text.contains('network is unreachable') ||
        text.contains('network unreachable') ||
        text.contains('no route to host') ||
        text.contains('network is down')) {
      return ReachabilityCause.noNetwork;
    }
    if (const {111, 61}.contains(code) || text.contains('connection refused')) {
      return ReachabilityCause.refused;
    }
    if (text.contains('connection reset') ||
        text.contains('broken pipe') ||
        text.contains('connection abort') ||
        text.contains('connection closed')) {
      return ReachabilityCause.interrupted;
    }
    if (text.contains('timed out')) return ReachabilityCause.timeout;
    return ReachabilityCause.unknown;
  }
  if (error is HttpException) return ReachabilityCause.interrupted;
  final text = error.toString().toLowerCase();
  if (text.contains('handshake') || text.contains('certificate')) {
    return ReachabilityCause.tls;
  }
  if (text.contains('failed host lookup')) return ReachabilityCause.dns;
  if (text.contains('network is unreachable')) {
    return ReachabilityCause.noNetwork;
  }
  if (text.contains('connection refused')) return ReachabilityCause.refused;
  if (text.contains('connection reset') || text.contains('connection closed')) {
    return ReachabilityCause.interrupted;
  }
  return null;
}

/// What happened, in the reader's words.
String reachabilityCauseLabel(ReachabilityCause cause) => switch (cause) {
  ReachabilityCause.noNetwork => 'لا اتصال في الجوال الآن',
  // Q-32, critique ع3: the app's name, never «الخادم».
  ReachabilityCause.dns => 'لم نجد عنوان اعّرست على هذه الشبكة',
  ReachabilityCause.tls => 'لم يكتمل الاتصال الآمن',
  ReachabilityCause.refused => 'اعّرست لا يرد الآن',
  ReachabilityCause.timeout => 'تأخر الرد',
  ReachabilityCause.interrupted => 'انقطع الاتصال قبل أن يكتمل',
  ReachabilityCause.serverError => 'الخلل من عندنا',
  ReachabilityCause.unknown => 'لم نتمكن من الوصول إلى اعّرست',
};

/// What to do about it.
// Critique ط2: the network layer does not know who reads, so the step is
// said without a verb to a man or a woman.
String reachabilityCauseAdvice(ReachabilityCause cause) => switch (cause) {
  ReachabilityCause.noNetwork => 'المحاولة تنجح حين يعود الاتصال.',
  ReachabilityCause.dns => 'شبكة أخرى أو المحاولة بعد قليل تحلّها غالبًا.',
  ReachabilityCause.tls => 'تحديث التطبيق أو شبكة أخرى يحلّها غالبًا.',
  ReachabilityCause.refused ||
  ReachabilityCause.timeout ||
  ReachabilityCause.interrupted ||
  ReachabilityCause.serverError => 'المحاولة بعد قليل تنجح غالبًا.',
  ReachabilityCause.unknown => 'المحاولة تنجح حين يعود الاتصال.',
};

/// The one place that knows whether the server answered last. Every
/// response from it (any status) marks it reachable; every transport
/// failure marks it unreachable with its measured cause. The sync service
/// and the banner read this instead of guessing from a single failure.
class ServerReachability extends ChangeNotifier {
  ServerReachability({DateTime Function()? clock}) : _clock = clock ?? appNow;

  final DateTime Function() _clock;
  bool _reachable = true;
  ReachabilityFailure? _lastFailure;
  DateTime? _lastReachedAt;

  /// How many answers the server gave; a request carries the count it left
  /// with ([noteSent]), so its failure knows whether the server answered
  /// after it left.
  int _answers = 0;
  static const _answersAtSendKey = 'aarast_reachability_answers_at_send';

  /// The request waits less than the server is usually given to answer.
  static const _shortWaitKey = 'aarast_reachability_short_wait';

  bool get reachable => _reachable;
  ReachabilityFailure? get lastFailure => _lastFailure;
  DateTime? get lastReachedAt => _lastReachedAt;

  /// A request leaves for the server now. [usualWait] is how long the
  /// server is usually given to answer; a request given less (a sign-out's
  /// own second and a half) that misses its wait has missed its own budget,
  /// not found the server out of reach (NEW-960).
  void noteSent(RequestOptions options, {Duration? usualWait}) {
    options.extra[_answersAtSendKey] = _answers;
    final wait = options.receiveTimeout;
    if (usualWait != null && wait != null && wait < usualWait) {
      options.extra[_shortWaitKey] = true;
    }
  }

  /// The server answered (even with an error): the transport works.
  void noteReached() {
    _lastReachedAt = _clock();
    _answers++;
    if (_reachable) return;
    _reachable = true;
    notifyListeners();
  }

  void noteFailure(ReachabilityFailure failure) {
    _lastFailure = failure;
    _reachable = false;
    notifyListeners();
  }

  /// Reads one request outcome: answered, or failed in transport.
  void observe(DioException error) {
    if (error.response != null) {
      noteReached();
      return;
    }
    final cause = classifyTransportFailure(error);
    if (cause == null) return;
    final failure = ReachabilityFailure(
      cause: cause,
      at: _clock(),
      path: error.requestOptions.path,
      detail: error.error?.toString() ?? error.message,
    );
    final answersAtSend = error.requestOptions.extra[_answersAtSendKey];
    final missedShortWait =
        cause == ReachabilityCause.timeout &&
        error.requestOptions.extra[_shortWaitKey] == true;
    if (missedShortWait ||
        (answersAtSend is int && _answers > answersAtSend)) {
      // The server answered another request after this one left, or the
      // request missed a wait shorter than the server is usually given, so
      // this failure is the request's own (a slow route, one lost
      // connection, its own budget), not the server out of reach. It stays
      // in the connection report.
      _lastFailure = failure;
      notifyListeners();
      return;
    }
    noteFailure(failure);
  }
}
