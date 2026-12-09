import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../core/diagnostics/app_logger.dart';

/// D139: the sign-in methods this phone shows, after the server said which
/// are on (`GET /api/v1/auth/methods`) and the phone said which it can run.
typedef AccountOptions = ({bool google, bool apple, bool email});

/// What Google or Apple handed the phone: the proof the server checks
/// ([credential]), the name Apple gives once, and the address Google showed
/// ([email]). [email] stays on the phone: it fills the email code screen when
/// the server answers that this address already has an account
/// (`AUTH_LINK_FROM_EMAIL`), and is never sent or logged.
typedef AccountCredential = ({
  String provider,
  String credential,
  String? name,
  String? email,
});

/// Why Google or Apple did not hand over an account, as the phone can tell.
enum NativeSignInFailureKind {
  /// Google found no account on this phone to choose.
  noAccount,

  /// Google could not be reached.
  offline,

  /// This build is not set up with Google (a client id, or the app's
  /// signing fingerprint not registered with Google).
  notConfigured,

  /// The phone's own services cannot run this sign-in.
  unsupported,

  /// The sign-in window was cut off before it finished.
  interrupted,

  /// The answer could not be read.
  unreadable,

  /// Any other refusal.
  failed,
}

/// A local refusal from Google or Apple: no request reached our server, so
/// it is never said as «الخلل من عندنا». [code] is the library's own code,
/// for the app's log; it carries nothing personal.
class NativeSignInFailure implements Exception {
  const NativeSignInFailure(this.provider, this.kind, this.code, [this.detail]);

  final String provider;
  final NativeSignInFailureKind kind;
  final String code;

  /// The library's own words, for the app's log (Google's error text,
  /// never the person's account).
  final String? detail;

  @override
  String toString() => 'NativeSignInFailure($provider, $code)';
}

/// The Google and Apple sign-in on this phone: the one boundary the app
/// does not run itself. A test hands its own in its place.
class NativeAccountProvider {
  const NativeAccountProvider();

  /// The server's OAuth client, whose audience the server checks.
  static const _serverClientId = String.fromEnvironment(
    'AARAST_GOOGLE_SERVER_CLIENT_ID',
  );
  static Future<void>? _googleInitialization;

  /// The phone's system, or null where Google and Apple never run here
  /// (the web build).
  TargetPlatform? get platform => kIsWeb ? null : defaultTargetPlatform;

  /// This build carries Google's server client id. On iOS the app's own
  /// client is `GIDClientID` in Info.plist, built with its reversed URL
  /// scheme from one value (ios/Flutter/GoogleSignIn.xcconfig), so the two
  /// never differ; a build without it is refused by Google as a
  /// configuration error ([NativeSignInFailureKind.notConfigured]).
  bool get googleConfigured => _serverClientId.isNotEmpty;

  /// [server] (what the server has on) as this phone shows it (D139):
  /// - Apple only on iOS;
  /// - Google on Android, and on iOS only beside Apple (App Store rule 4.8:
  ///   an app that offers Google on iOS offers Apple too);
  /// - a method that cannot run here is not shown at all, never greyed out.
  AccountOptions visible(AccountOptions server) {
    final apple = server.apple && platform == TargetPlatform.iOS;
    final google =
        server.google &&
        googleConfigured &&
        (platform == TargetPlatform.android ||
            (platform == TargetPlatform.iOS && apple));
    return (google: google, apple: apple, email: server.email);
  }

  /// Opens Google's or Apple's own sign-in. Null when the person closed it
  /// (said nowhere); a [NativeSignInFailure] for any other refusal.
  Future<AccountCredential?> choose(String provider) async {
    try {
      return provider == 'google' ? await _google() : await _apple();
    } on NativeSignInFailure catch (failure) {
      appLogEvent(
        'NATIVE_SIGN_IN_FAILED',
        category: AppLogCategory.auth,
        level: AppLogLevel.warning,
        reason: failure.kind.name,
        source: 'NativeAccountProvider.choose',
        attributes: {
          'provider': provider,
          'code': failure.code,
          if (failure.detail != null)
            'detail': failure.detail!.length > 120
                ? failure.detail!.substring(0, 120)
                : failure.detail!,
        },
      );
      rethrow;
    }
  }

  /// Google's recommendation for a returning person on Android: a Google
  /// account this phone already gave this app comes back without a chooser
  /// (`attemptLightweightAuthentication`). Null when none comes back, when
  /// it is dismissed, or on anything else: it is a shortcut, never a failure
  /// to report.
  Future<AccountCredential?> chooseReturningGoogle() async {
    if (!googleConfigured || platform != TargetPlatform.android) return null;
    try {
      await _initializeGoogle();
      final attempt = GoogleSignIn.instance.attemptLightweightAuthentication();
      final account = attempt == null ? null : await attempt;
      final token = account?.authentication.idToken;
      if (account == null || token == null) return null;
      return (
        provider: 'google',
        credential: token,
        name: null,
        email: account.email,
      );
    } on Object {
      _googleInitialization = null;
      return null;
    }
  }

  Future<void> _initializeGoogle() {
    final init = _googleInitialization ??= GoogleSignIn.instance.initialize(
      serverClientId: _serverClientId,
    );
    return init;
  }

  Future<AccountCredential?> _google() async {
    final google = GoogleSignIn.instance;
    try {
      await _initializeGoogle();
      // A choice each time: the person may want another of the phone's
      // Google accounts than the last one.
      await google.signOut();
      final account = await google.authenticate();
      final token = account.authentication.idToken;
      if (token == null) {
        throw const NativeSignInFailure(
          'google',
          NativeSignInFailureKind.unreadable,
          'missing_id_token',
        );
      }
      return (
        provider: 'google',
        credential: token,
        name: null,
        email: account.email,
      );
    } on GoogleSignInException catch (error) {
      _googleInitialization = null;
      if (error.code == GoogleSignInExceptionCode.canceled &&
          !googleCancelHidesRefusal(error.description)) {
        return null;
      }
      throw NativeSignInFailure(
        'google',
        googleFailureKind(error.code, error.description),
        error.code.name,
        error.description,
      );
    } on PlatformException catch (error) {
      _googleInitialization = null;
      throw NativeSignInFailure(
        'google',
        NativeSignInFailureKind.failed,
        error.code,
      );
    }
  }

  Future<AccountCredential?> _apple() async {
    try {
      final account = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.fullName,
          AppleIDAuthorizationScopes.email,
        ],
      );
      final name = [
        account.givenName,
        account.familyName,
      ].whereType<String>().join(' ').trim();
      return (
        provider: 'apple',
        credential: account.authorizationCode,
        name: name.isEmpty ? null : name,
        email: null,
      );
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) return null;
      throw NativeSignInFailure(
        'apple',
        appleFailureKind(error.code),
        error.code.name,
      );
    } on SignInWithAppleNotSupportedException {
      throw const NativeSignInFailure(
        'apple',
        NativeSignInFailureKind.unsupported,
        'not_supported',
      );
    } on SignInWithAppleException {
      throw const NativeSignInFailure(
        'apple',
        NativeSignInFailureKind.failed,
        'credentials',
      );
    }
  }
}

/// Google's code as the reader is told it. Android's credential manager
/// says «no account» as an unknown error whose description starts «No
/// credential available» (google_sign_in_android 7.2: `noCredential`), and
/// «not supported here» as a configuration error described «Credential
/// Manager not supported»; iOS says a lost connection as an unknown error
/// from the URL system. [description] is read for those words only.
@visibleForTesting
NativeSignInFailureKind googleFailureKind(
  GoogleSignInExceptionCode code,
  String? description,
) {
  final said = description ?? '';
  return switch (code) {
    // Only a cancel that hides Google's refusal reaches here.
    GoogleSignInExceptionCode.canceled ||
    GoogleSignInExceptionCode.clientConfigurationError =>
      NativeSignInFailureKind.notConfigured,
    GoogleSignInExceptionCode.providerConfigurationError
        when said.contains('not supported') =>
      NativeSignInFailureKind.unsupported,
    GoogleSignInExceptionCode.providerConfigurationError =>
      NativeSignInFailureKind.notConfigured,
    GoogleSignInExceptionCode.interrupted ||
    GoogleSignInExceptionCode.uiUnavailable =>
      NativeSignInFailureKind.interrupted,
    GoogleSignInExceptionCode.unknownError
        when said.startsWith('No credential available') =>
      NativeSignInFailureKind.noAccount,
    GoogleSignInExceptionCode.unknownError
        when said.contains('NSURLErrorDomain') ||
            said.toLowerCase().contains('network') =>
      NativeSignInFailureKind.offline,
    _ => NativeSignInFailureKind.failed,
  };
}

/// Android's credential manager says some of Google's refusals as the person
/// cancelling: a build whose signing key is not registered with Google shows
/// the chooser, takes the account, then answers «cancelled» with Google's own
/// status inside (`[16] Account reauth failed`, `[10]` developer error,
/// `[28444]` console). Read as a close, the button did nothing (1.0.0 (11)
/// from Play, 2026-12-09). The person's own close says «cancelled by the
/// user» (with or without `[16]`) and stays silent.
@visibleForTesting
bool googleCancelHidesRefusal(String? description) {
  final said = (description ?? '').toLowerCase();
  return said.contains('reauth') ||
      said.contains('[10]') ||
      said.contains('28444') ||
      said.contains('developer');
}

/// Apple's code as the reader is told it.
@visibleForTesting
NativeSignInFailureKind appleFailureKind(AuthorizationErrorCode code) {
  return switch (code) {
    AuthorizationErrorCode.invalidResponse =>
      NativeSignInFailureKind.unreadable,
    AuthorizationErrorCode.notInteractive ||
    AuthorizationErrorCode.notHandled => NativeSignInFailureKind.interrupted,
    _ => NativeSignInFailureKind.failed,
  };
}
