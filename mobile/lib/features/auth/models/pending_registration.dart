/// Kept in navigation memory only while the user owns the OTP challenge.
/// It is never written to local storage, logs, or route query parameters.
/// D194: the account is the number, proven once by the WhatsApp code, and
/// the password chosen on the sign-up screen, sent with that code.
class PendingRegistration {
  const PendingRegistration({
    required this.name,
    required this.phone,
    required this.password,
  });

  final String name;
  final String phone;
  final String password;
}
