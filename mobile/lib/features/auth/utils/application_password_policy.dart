import 'dart:convert';

import '../../../core/l10n/aarast_text.dart';

const int applicationPasswordMaxUtf8Bytes = 72;

/// RA-BE-149: the server takes a new password of 8 characters or more.
const int applicationPasswordMinLength = 8;

bool isApplicationPasswordWithinByteLimit(String password) {
  return utf8.encode(password).length <= applicationPasswordMaxUtf8Bytes;
}

/// D194: what is wrong with a new password typed at sign-up, in the
/// reader's [gender] form; null when the server will take it.
String? newApplicationPasswordError(String value, String gender) {
  if (value.isEmpty) return aarastText.signUpPasswordEmpty(gender);
  if (value.length < applicationPasswordMinLength) {
    return aarastText.signUpPasswordShort(gender);
  }
  if (!isApplicationPasswordWithinByteLimit(value)) {
    return aarastText.signUpPasswordLong;
  }
  return null;
}
