import '../experience_v3/aarast_journey_profile.dart' show ReaderVoice;
import '../network/api_client.dart';

class CachePolicy {
  const CachePolicy._();

  static String get offlineReadMessage => ReaderVoice.say(
    'أنت بلا اتصال الآن، ونعرض لك آخر نسخة محفوظة',
    'أنتِ بلا اتصال الآن، ونعرض لك آخر نسخة محفوظة',
  );
  static const offlineWriteMessage = 'حُفظ على الجوال، ونرسله حين يعود الاتصال';
  static String get localPlanningSaveMessage => ReaderVoice.say(
    'حُفظ على جوالك. سجّل الدخول لاحقًا لتُحفظ خطتك في حسابك.',
    'حُفظ على جوالك. سجّلي الدخول لاحقًا لتُحفظ خطتك في حسابك.',
  );

  static bool shouldUseCache(Object error) {
    return error is ApiException && error.isNetworkFailure;
  }

  static bool shouldQueueWrite(Object error) {
    return error is ApiException && error.isNetworkFailure;
  }

  /// Idempotent writes can also preserve an ambiguous 5xx outcome because the
  /// caller owns one request id from the first attempt through queue replay.
  static bool shouldQueueReplay(Object error) {
    return error is ApiException && error.isAmbiguousMutationFailure;
  }
}
