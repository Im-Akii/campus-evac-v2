import 'dart:io';

import 'package:campus_evac_server/src/web/cache_start.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

void main() {
  late RelicServer server;
  final browser = HttpClient();

  setUpAll(() async {
    final private = Headers.build(
      (headers) => headers.cacheControl = CacheControlHeader(
        noCache: true,
        privateCache: true,
      ),
    );
    final app = RelicApp()
      ..use('/', const CacheStart({'/', '/config.json', '/broken'}).call)
      ..get('/broken', (_) => Response.notFound(headers: private))
      ..get('/**', (_) => Response.ok(headers: private));
    server = await app.serve(address: InternetAddress.loopbackIPv4, port: 0);
  });

  tearDownAll(() async {
    browser.close(force: true);
    await server.close();
  });

  Future<String> cacheControl(String path) async {
    final request = await browser.get('127.0.0.1', server.port, path);
    final response = await request.close();
    await response.drain<void>();
    return response.headers.value('cache-control')!;
  }

  test('the start of the app may be kept in front of the server', () async {
    for (final path in ['/', '/?from=a-friend', '/config.json']) {
      final rule = await cacheControl(path);
      expect(rule, allOf(contains('public'), contains('s-maxage=2592000')));
      expect(rule, contains('max-age=0'), reason: 'browsers check every time');
      expect(rule, isNot(contains('no-cache')));
    }
  });

  test('nothing else is, so it reaches the server', () async {
    for (final path in ['/wake', '/broken']) {
      expect(await cacheControl(path), contains('no-cache'));
    }
  });
}
