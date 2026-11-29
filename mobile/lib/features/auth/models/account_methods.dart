import '../../../core/session/safe_user.dart';

/// D139 (6): asked with the account a sign-in reached, before its session is
/// saved on the phone. False keeps the phone as it was.
typedef SessionAdmission = Future<bool> Function(SafeUser account);

/// The person chose to keep this phone's unsent changes over the sign-in
/// ([SessionAdmission]): nothing was saved, and nothing is said as an error.
class SessionDeclined implements Exception {
  const SessionDeclined();

  @override
  String toString() => 'SessionDeclined';
}

/// D139 (5): the sign-in methods tied to the signed-in account
/// (`GET /api/v1/auth/methods/linked`).
class LinkedAccountMethods {
  const LinkedAccountMethods({
    this.phone,
    this.google = false,
    this.apple = false,
    this.email,
  });

  factory LinkedAccountMethods.fromJson(Map<String, dynamic> json) {
    String? text(Object? value) {
      final clean = value?.toString().trim();
      return clean == null || clean.isEmpty ? null : clean;
    }

    return LinkedAccountMethods(
      phone: text(json['phone']),
      google: json['google'] == true,
      apple: json['apple'] == true,
      email: text(json['email']),
    );
  }

  /// The verified number, which is a sign-in method too.
  final String? phone;
  final bool google;
  final bool apple;
  final String? email;

  /// How many ways in the account has; the last one cannot be untied.
  int get count =>
      [phone != null, google, apple, email != null].where((on) => on).length;

  bool has(String method) => switch (method) {
    'phone' => phone != null,
    'google' => google,
    'apple' => apple,
    'email' => email != null,
    _ => false,
  };
}
