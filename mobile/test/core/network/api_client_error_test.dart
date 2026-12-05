import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/offline/cache_policy.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApiException backend error copy', () {
    test('network failures use the required product copy', () {
      final exception = ApiException.fromDio(
        DioException(
          requestOptions: RequestOptions(path: '/providers'),
          type: DioExceptionType.connectionError,
          error: Exception('Socket closed'),
        ),
      );

      // Changed on purpose (Q-32, critique ط2/ع3, 2026-11-16): no «الخادم»,
      // and no verb to a man or a woman from a layer that does not know who
      // reads.
      expect(exception.message, 'لا اتصال الآن. المحاولة تنجح حين يعود.');
      expect(exception.isNetworkFailure, isTrue);
      expect(exception.isAmbiguousMutationFailure, isTrue);
    });

    test('send timeout is an ambiguous mutation failure', () {
      final exception = ApiException.fromDio(
        DioException(
          requestOptions: RequestOptions(path: '/api/v1/costs'),
          type: DioExceptionType.sendTimeout,
        ),
      );

      expect(exception.isNetworkFailure, isTrue);
      expect(exception.isAmbiguousMutationFailure, isTrue);
    });

    test('server errors preserve status and are ambiguous for mutations', () {
      final requestOptions = RequestOptions(path: '/api/v1/costs');
      final exception = ApiException.fromDio(
        DioException(
          requestOptions: requestOptions,
          response: Response<Object?>(
            requestOptions: requestOptions,
            statusCode: 500,
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      expect(exception.statusCode, 500);
      expect(exception.isNetworkFailure, isFalse);
      expect(exception.isAmbiguousMutationFailure, isTrue);
      expect(CachePolicy.shouldQueueWrite(exception), isFalse);
      expect(CachePolicy.shouldQueueReplay(exception), isTrue);
    });

    test('client errors are never ambiguous mutation failures', () {
      final requestOptions = RequestOptions(path: '/api/v1/costs');
      final exception = ApiException.fromDio(
        DioException(
          requestOptions: requestOptions,
          response: Response<Object?>(
            requestOptions: requestOptions,
            statusCode: 422,
            data: const {'message': 'المبلغ غير صحيح'},
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      expect(exception.statusCode, 422);
      expect(exception.isAmbiguousMutationFailure, isFalse);
      expect(CachePolicy.shouldQueueWrite(exception), isFalse);
      expect(CachePolicy.shouldQueueReplay(exception), isFalse);
    });

    test('typed cooldown errors preserve the server retry window', () {
      final requestOptions = RequestOptions(
        path: '/api/v1/wedding-plans/plan-1/invites/invite-1/reissue',
      );
      final exception = ApiException.fromDio(
        DioException(
          requestOptions: requestOptions,
          response: Response<Object?>(
            requestOptions: requestOptions,
            statusCode: 429,
            data: const {
              'statusCode': 429,
              'code': 'INVITE_REISSUE_COOLDOWN',
              'message': 'Invite delivery was attempted recently.',
              'retryAfterSeconds': 37,
            },
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      expect(exception.serverCode, 'INVITE_REISSUE_COOLDOWN');
      expect(exception.retryAfterSeconds, 37);
      expect(exception.isAmbiguousMutationFailure, isFalse);
    });

    // D112 (Q-14), the owner's word: the server says which code limit was
    // reached and how long is left, and the phone shows that sentence. It
    // showed «انتظر شوي» for a minute's wait and a day's alike (RA-MO-110).
    test('a code limit is said in the server\'s own words', () {
      final requestOptions = RequestOptions(path: '/api/v1/auth/otp/request');
      final exception = ApiException.fromDio(
        DioException(
          requestOptions: requestOptions,
          response: Response<Object?>(
            requestOptions: requestOptions,
            statusCode: 429,
            data: const {
              'statusCode': 429,
              'code': 'OTP_LIMIT_PHONE_HOUR',
              'message':
                  'هذا الرقم طلب 5 رموز في ساعة. يتاح رمز جديد بعد 50 دقيقة.',
              'retryAfterSeconds': 3000,
            },
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      expect(
        exception.message,
        'هذا الرقم طلب 5 رموز في ساعة. يتاح رمز جديد بعد 50 دقيقة.',
      );
      expect(exception.serverCode, 'OTP_LIMIT_PHONE_HOUR');
      expect(exception.retryAfterSeconds, 3000);
    });

    // Only the code limits: any other auth refusal keeps the phone's own
    // words, and a limit that arrives without Arabic never shows English.
    test('another auth 429, or a limit without Arabic, stays generic', () {
      ApiException refused(Map<String, Object?> data) {
        final requestOptions = RequestOptions(path: '/api/v1/auth/otp/request');
        return ApiException.fromDio(
          DioException(
            requestOptions: requestOptions,
            response: Response<Object?>(
              requestOptions: requestOptions,
              statusCode: 429,
              data: data,
            ),
            type: DioExceptionType.badResponse,
          ),
        );
      }

      // Changed on purpose (critique ط2): said for any reader.
      const generic = 'طلبات كثيرة متتالية. المحاولة بعد قليل تنجح.';
      expect(
        refused(const {
          'statusCode': 429,
          'message': 'طلبات رمز التحقق كثيرة. حاول لاحقًا.',
        }).message,
        generic,
      );
      expect(
        refused(const {
          'statusCode': 429,
          'code': 'OTP_LIMIT_PHONE_DAY',
          'message': 'Too many codes.',
        }).message,
        generic,
      );
    });

    test('401 keeps the typed server code and hides credential details', () {
      final requestOptions = RequestOptions(path: '/api/v1/auth/login');
      final exception = ApiException.fromDio(
        DioException(
          requestOptions: requestOptions,
          response: Response<Object?>(
            requestOptions: requestOptions,
            statusCode: 401,
            data: const {
              'statusCode': 401,
              'code': 'INVALID_CREDENTIALS',
              'message': 'Invalid credentials',
            },
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      expect(exception.statusCode, 401);
      expect(exception.serverCode, 'INVALID_CREDENTIALS');
      expect(exception.message, 'الرقم أو كلمة المرور غير صحيحة.');
      expect(exception.message, isNot(contains('Invalid')));
    });

    test('401 preserves non-credential auth guidance codes', () {
      final requestOptions = RequestOptions(path: '/api/v1/auth/login');
      final exception = ApiException.fromDio(
        DioException(
          requestOptions: requestOptions,
          response: Response<Object?>(
            requestOptions: requestOptions,
            statusCode: 401,
            data: const {
              'statusCode': 401,
              'code': 'PHONE_VERIFICATION_REQUIRED',
              'message': 'Phone verification is required',
            },
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      expect(exception.serverCode, 'PHONE_VERIFICATION_REQUIRED');
      expect(exception.statusCode, 401);
    });

    test('OTP transport failure keeps its code and uses product Arabic', () {
      final requestOptions = RequestOptions(path: '/api/v1/auth/login');
      final exception = ApiException.fromDio(
        DioException(
          requestOptions: requestOptions,
          response: Response<Object?>(
            requestOptions: requestOptions,
            statusCode: 503,
            data: const {
              'statusCode': 503,
              'code': 'OTP_DELIVERY_UNAVAILABLE',
              'message': 'OTP delivery is temporarily unavailable',
            },
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      expect(exception.serverCode, 'OTP_DELIVERY_UNAVAILABLE');
      expect(exception.statusCode, 503);
      expect(
        exception.message,
        'لم نتمكن من إرسال الرمز على واتساب. يجب أن يكون الرقم صحيحًا وعليه واتساب، والمحاولة مجددًا تنجح غالبًا.',
      );
      expect(exception.message, isNot(contains('OTP delivery')));
    });

    // D160 step 2: the channel down on the server's side reads as such at
    // the network boundary, for every screen that asks a code.
    test('a WhatsApp channel outage keeps its code and its own words', () {
      final requestOptions = RequestOptions(path: '/api/v1/auth/otp/request');
      final exception = ApiException.fromDio(
        DioException(
          requestOptions: requestOptions,
          response: Response<Object?>(
            requestOptions: requestOptions,
            statusCode: 503,
            data: const {
              'statusCode': 503,
              'code': 'OTP_CHANNEL_UNAVAILABLE',
              'message': 'server words',
              'retryAfterSeconds': 30,
            },
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      expect(exception.serverCode, 'OTP_CHANNEL_UNAVAILABLE');
      expect(exception.statusCode, 503);
      expect(exception.retryAfterSeconds, 30);
      expect(
        exception.message,
        'لم يُرسل الرمز. رسائل واتساب متوقفة عندنا الآن. اطلبه بعد قليل.',
      );
    });

    test('OTP transport failure code is read from a nested envelope', () {
      final requestOptions = RequestOptions(
        path: '/api/v1/auth/password-reset/request',
      );
      final exception = ApiException.fromDio(
        DioException(
          requestOptions: requestOptions,
          response: Response<Object?>(
            requestOptions: requestOptions,
            statusCode: 503,
            data: const {
              'statusCode': 503,
              'message': {
                'code': 'OTP_DELIVERY_UNAVAILABLE',
                'message': 'OTP delivery is temporarily unavailable',
              },
            },
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      expect(exception.serverCode, 'OTP_DELIVERY_UNAVAILABLE');
      expect(
        exception.message,
        'لم نتمكن من إرسال الرمز على واتساب. يجب أن يكون الرقم صحيحًا وعليه واتساب، والمحاولة مجددًا تنجح غالبًا.',
      );
    });

    test('untyped English 401 copy is replaced by generic Arabic', () {
      final requestOptions = RequestOptions(path: '/api/v1/auth/login');
      final exception = ApiException.fromDio(
        DioException(
          requestOptions: requestOptions,
          response: Response<Object?>(
            requestOptions: requestOptions,
            statusCode: 401,
            data: const {'message': 'Invalid credentials'},
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      expect(exception.statusCode, 401);
      expect(exception.serverCode, isNull);
      expect(exception.message, 'بيانات الدخول غير صحيحة أو انتهى دخولك.');
      expect(exception.message, isNot(contains('Invalid')));
    });

    test('untyped English auth validation copy is replaced by Arabic', () {
      final requestOptions = RequestOptions(
        path: '/api/v1/auth/password-reset/confirm',
      );
      final exception = ApiException.fromDio(
        DioException(
          requestOptions: requestOptions,
          response: Response<Object?>(
            requestOptions: requestOptions,
            statusCode: 400,
            data: const {
              'message': [
                'newPassword must be longer than or equal to 6 characters',
              ],
            },
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      expect(exception.statusCode, 400);
      // In the app's dialect (RA-MO-116): asks to check what was typed.
      // Changed on purpose (critique ط2): said for any reader.
      expect(exception.message, contains('في المكتوب شيء يحتاج إلى تعديل'));
      expect(exception.message, isNot(contains('newPassword')));
      expect(exception.message, isNot(contains('characters')));
    });

    test('post-proof missing account guidance is always Arabic', () {
      final requestOptions = RequestOptions(
        path: '/api/v1/auth/password-reset/confirm',
      );
      final exception = ApiException.fromDio(
        DioException(
          requestOptions: requestOptions,
          response: Response<Object?>(
            requestOptions: requestOptions,
            statusCode: 404,
            data: const {
              'statusCode': 404,
              'code': 'ACCOUNT_NOT_FOUND_AFTER_PHONE_PROOF',
              'message': 'No account exists for this verified phone',
            },
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      expect(exception.serverCode, 'ACCOUNT_NOT_FOUND_AFTER_PHONE_PROOF');
      // In the app's dialect (RA-MO-117): no account on the number, and the
      // way to a new one.
      expect(exception.message, contains('ليس له حساب في التطبيق'));
      expect(exception.message, contains('حسابًا جديدًا'));
      expect(exception.message, isNot(contains('No account')));
    });

    test('technical Cannot route responses are hidden from users', () {
      final requestOptions = RequestOptions(path: '/providers');
      final exception = ApiException.fromDio(
        DioException(
          requestOptions: requestOptions,
          response: Response<Object?>(
            requestOptions: requestOptions,
            statusCode: 404,
            data: const {'message': 'Cannot GET /providers'},
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      // D88: a route the server does not know means the server is older
      // than the app; said so, with a code a screen can act on.
      expect(exception.message, aarastServerOlderMessage);
      expect(exception.serverCode, 'SERVER_OLDER_THAN_APP');
      expect(exception.message, isNot(contains('Cannot GET')));
    });

    test('task permission revocation uses the stable Arabic product copy', () {
      final requestOptions = RequestOptions(path: '/api/v1/tasks/task-1');
      final exception = ApiException.fromDio(
        DioException(
          requestOptions: requestOptions,
          response: Response<Object?>(
            requestOptions: requestOptions,
            statusCode: 403,
            data: const {
              'statusCode': 403,
              'code': 'TASK_PERMISSION_REVOKED',
              'message': 'You no longer have permission to complete this task',
            },
          ),
          type: DioExceptionType.badResponse,
        ),
      );

      expect(exception.statusCode, 403);
      expect(exception.serverCode, 'TASK_PERMISSION_REVOKED');
      expect(exception.message, 'لم تعد عندك صلاحية على هذه المهمة');
      expect(exception.message, isNot(contains('permission')));
    });

    // V1 checklist 5.4: no English server detail ever reaches the user.
    ApiException failure(int status, Object? data) {
      final requestOptions = RequestOptions(path: '/api/v1/tasks/task-1');
      return ApiException.fromDio(
        DioException(
          requestOptions: requestOptions,
          response: Response<Object?>(
            requestOptions: requestOptions,
            statusCode: status,
            data: data,
          ),
          type: DioExceptionType.badResponse,
        ),
      );
    }

    test('untyped English errors become Arabic with a next step', () {
      // Changed on purpose (critique ط2, Q-32): each still names its next
      // step, said for any reader and without «الخادم».
      final cases = <int, String>{
        400: 'في المكتوب شيء يحتاج إلى تعديل',
        403: 'صلاحية من صاحب الخطة',
        404: 'لم يعد موجودًا',
        409: 'بعد تحديث الشاشة',
        429: 'بعد قليل',
        500: 'لم يصلنا رد سليم',
      };
      for (final entry in cases.entries) {
        final exception = failure(entry.key, const {
          'message': ['title must not be empty'],
        });
        expect(
          exception.message,
          contains(entry.value),
          reason: '${entry.key}',
        );
        expect(exception.message, isNot(contains('title')));
        expect(exception.statusCode, entry.key);
      }
      expect(
        failure(404, const {'message': 'Task not found'}).message,
        isNot(contains('Task')),
      );
    });

    test('the server\'s own Arabic message still reaches the user', () {
      final exception = failure(400, const {'message': 'عنوان المهمة مطلوب'});
      expect(exception.message, 'عنوان المهمة مطلوب');
    });

    // J2-11: each sharing refusal says what happened, in Yemeni words,
    // instead of a status-based line that blames the data or the page.
    test('J2-11: sharing codes reach the user as one plain sentence', () {
      const cases = <String, (int, String)>{
        'CANNOT_INVITE_SELF': (400, 'هذا رقمك أنت، الدعوة لغيرك'),
        'ALREADY_A_MEMBER': (409, 'هذا الرقم مشارك في الخطة من قبل'),
        'INVITE_ALREADY_PENDING': (
          409,
          'الدعوة مرسلة إلى هذا الرقم من قبل. التذكير يكفي بدل دعوة أخرى',
        ),
        'PLAN_ARCHIVED_READ_ONLY': (409, 'الخطة في الذكريات، ولا تُعدَّل'),
        'VIEWER_CANNOT_EDIT': (
          400,
          '«مشاهد» لا يعدّل شيئًا. الدور الآخر هو الذي يعدّل',
        ),
        'MEMBERSHIP_CHANGED_SINCE_LEAVE_REQUEST': (
          409,
          'تغيّرت صلاحياتك قبل قليل، وحدّثنا الخطة. حاول الخروج مجددًا.',
        ),
      };
      for (final MapEntry(key: code, value: (status, message))
          in cases.entries) {
        final exception = failure(status, {
          'statusCode': status,
          'code': code,
          'message': 'English detail for $code',
        });
        expect(exception.message, message, reason: code);
        expect(exception.serverCode, code, reason: code);
        expect(exception.statusCode, status, reason: code);
      }
    });

    // RA-BE-95, RA-BE-26: a request to a provider who cannot take it says
    // why, in the app's words, whatever the server wrote.
    test('a provider who takes no new request is said so plainly', () {
      const cases = <String, String>{
        'PROVIDER_NOT_ACTIVE':
            'المزوّد موقوف الآن، ولا يستقبل رسائل ولا طلبات.',
        'PROVIDER_LEAVING': 'هذا المزوّد يغلق حسابه، ولا يستقبل طلبات جديدة.',
      };
      for (final MapEntry(key: code, value: message) in cases.entries) {
        final exception = failure(409, {
          'statusCode': 409,
          'code': code,
          'message': 'English detail for $code',
        });
        expect(exception.message, message, reason: code);
        expect(exception.serverCode, code, reason: code);
      }
    });
  });
}
