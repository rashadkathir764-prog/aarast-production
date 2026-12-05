import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:aarast_mobile/core/offline/local_database_json.dart';
import 'package:aarast_mobile/core/offline/offline_sync_service.dart';
import 'package:aarast_mobile/features/account_contexts/data/account_contexts_api.dart';
import 'package:aarast_mobile/features/account_contexts/models/account_context.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account_context_test_data.dart';

void main() {
  test('listContexts uses the canonical protected endpoint', () async {
    late RequestOptions captured;
    final api = AccountContextsApi(
      _client((options) {
        captured = options;
        return [
          accountContextJson(role: AccountContextRole.owner),
          accountContextJson(
            role: AccountContextRole.contributor,
            planId: 'p2',
          ),
          accountContextJson(role: AccountContextRole.provider),
        ];
      }),
    );

    final contexts = await api.listContexts();

    expect(captured.method, 'GET');
    expect(captured.path, '/api/v1/contexts');
    expect(contexts.map((item) => item.role), [
      AccountContextRole.owner,
      AccountContextRole.contributor,
      AccountContextRole.provider,
    ]);
  });

  // Owner's phone, 2026-12-05: after creating an account the app went back
  // to the start screen until it was closed. The paths read right after
  // sign-up kept an empty copy; the next read failed on a slow network and
  // that empty copy answered «no path», which sends the account to the
  // start screen. An empty copy says nothing about the account's paths.
  test(
    'an empty kept copy is not served when the server is out of reach',
    () async {
      var calls = 0;
      final client = ApiClient(tokenProvider: () async => 'token');
      client.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            calls++;
            if (calls == 1) {
              handler.resolve(
                Response<Object?>(
                  requestOptions: options,
                  statusCode: 200,
                  data: const <Object?>[],
                ),
              );
              return;
            }
            handler.reject(
              DioException.connectionTimeout(
                timeout: const Duration(seconds: 12),
                requestOptions: options,
              ),
            );
          },
        ),
      );
      final api = AccountContextsApi(client, offline: await _offline(client));

      expect(await api.listContexts(), isEmpty);
      await expectLater(api.listContexts(), throwsA(isA<ApiException>()));
    },
  );

  test('a kept copy with paths is still served when out of reach', () async {
    var calls = 0;
    final client = ApiClient(tokenProvider: () async => 'token');
    client.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          calls++;
          if (calls == 1) {
            handler.resolve(
              Response<Object?>(
                requestOptions: options,
                statusCode: 200,
                data: [accountContextJson(role: AccountContextRole.owner)],
              ),
            );
            return;
          }
          handler.reject(
            DioException.connectionTimeout(
              timeout: const Duration(seconds: 12),
              requestOptions: options,
            ),
          );
        },
      ),
    );
    final api = AccountContextsApi(client, offline: await _offline(client));

    expect((await api.listContexts()).single.role, AccountContextRole.owner);
    expect((await api.listContexts()).single.role, AccountContextRole.owner);
  });

  test(
    'validateContext posts contextKey and no client authority fields',
    () async {
      late RequestOptions captured;
      final api = AccountContextsApi(
        _client((options) {
          captured = options;
          return accountContextJson(
            role: AccountContextRole.contributor,
            planId: 'plan-2',
          );
        }),
      );

      final context = await api.validateContext('plan:plan-2:contributor');

      expect(captured.method, 'POST');
      expect(captured.path, '/api/v1/contexts/validate');
      expect(captured.data, {'contextKey': 'plan:plan-2:contributor'});
      expect(context.contextKey, 'plan:plan-2:contributor');
    },
  );

  test(
    'validateContext rejects blank, padded, and mismatched responses',
    () async {
      final api = AccountContextsApi(
        _client(
          (_) => accountContextJson(
            role: AccountContextRole.owner,
            planId: 'different-plan',
          ),
        ),
      );

      await expectLater(api.validateContext(''), throwsArgumentError);
      await expectLater(
        api.validateContext(' plan:plan-1:owner'),
        throwsArgumentError,
      );
      await expectLater(
        api.validateContext('plan:plan-1:owner'),
        throwsFormatException,
      );
    },
  );
}

Future<OfflineSyncService> _offline(ApiClient client) async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final database = JsonLocalDatabase(preferences);
  await database.initialize();
  return OfflineSyncService(database: database, apiClient: client);
}

ApiClient _client(Object? Function(RequestOptions options) responder) {
  final client = ApiClient(tokenProvider: () async => 'token');
  client.dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        handler.resolve(
          Response<Object?>(
            requestOptions: options,
            statusCode: 200,
            data: responder(options),
          ),
        );
      },
    ),
  );
  return client;
}
