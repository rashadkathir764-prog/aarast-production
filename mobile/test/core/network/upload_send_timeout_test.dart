import 'dart:typed_data';

import 'package:aarast_mobile/core/network/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

// Audit MOB-06: an upload (a receipt, a provider's photo) had a connect and
// a receive timeout and no send timeout, so on a dead 3G link it spun until
// the system gave up, minutes later.
void main() {
  test('an upload may take what its size needs on a slow link, and no more', () {
    expect(uploadSendTimeout(0), const Duration(seconds: 30));
    // 1 MB at 16 KB a second: 64 seconds, after the half minute to start.
    expect(uploadSendTimeout(1024 * 1024), const Duration(seconds: 94));
    expect(uploadSendTimeout(50 * 1024 * 1024), const Duration(minutes: 10));
  });

  test('every upload is sent with its send timeout', () async {
    final adapter = _Recorder();
    final uploads = Dio()..httpClientAdapter = adapter;
    final client = ApiClient(
      tokenProvider: () async => null,
      uploadDio: uploads,
    );
    final bytes = Uint8List(2 * 1024 * 1024);

    await client.putBytes(
      'https://storage.example/upload',
      bytes,
      contentType: 'image/jpeg',
    );

    expect(adapter.sent.single.sendTimeout, uploadSendTimeout(bytes.length));
  });
}

class _Recorder implements HttpClientAdapter {
  final List<RequestOptions> sent = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    sent.add(options);
    await requestStream?.drain<void>();
    return ResponseBody.fromString('', 200);
  }

  @override
  void close({bool force = false}) {}
}
