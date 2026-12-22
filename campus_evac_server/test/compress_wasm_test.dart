import 'dart:io';

import 'package:campus_evac_server/src/web/compress_wasm.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

void main() {
  final folder = Directory.systemTemp.createTempSync('campus-evac');
  final original = List.filled(200000, 7);
  late RelicServer server;
  final browser = HttpClient()..autoUncompress = false;

  setUpAll(() async {
    File('${folder.path}/app.wasm').writeAsBytesSync(original);
    File('${folder.path}/app.js').writeAsBytesSync(original);
    final files = StaticHandler.directory(folder, cacheControl: (_, _) => null);
    final app = RelicApp()
      ..use('/', CompressWasm().call)
      ..get('/**', files.asHandler);
    server = await app.serve(address: InternetAddress.loopbackIPv4, port: 0);
  });

  tearDownAll(() async {
    browser.close(force: true);
    await server.close();
    folder.deleteSync(recursive: true);
  });

  Future<(HttpClientResponse, List<int>)> get(
    String path, [
    Map<String, String> headers = const {},
  ]) async {
    final request = await browser.get('127.0.0.1', server.port, path);
    request.headers.removeAll(HttpHeaders.acceptEncodingHeader);
    headers.forEach(request.headers.set);
    final response = await request.close();
    return (response, await response.expand((part) => part).toList());
  }

  test('browsers get the app compressed', () async {
    final accept = {'accept-encoding': 'gzip, deflate, br'};
    for (var visit = 0; visit < 2; visit++) {
      final (response, body) = await get('/app.wasm', accept);
      expect(response.headers.value('content-encoding'), 'deflate');
      expect(response.headers.contentType?.mimeType, 'application/wasm');
      expect(response.contentLength, body.length);
      expect(body.length, lessThan(original.length ~/ 10));
      expect(zlib.decode(body), original);
    }
  });

  test('a browser that has the file already is told so', () async {
    final (first, _) = await get('/app.wasm', {'accept-encoding': 'gzip'});
    final (second, body) = await get('/app.wasm', {
      'accept-encoding': 'gzip',
      'if-none-match': first.headers.value('etag')!,
    });
    expect(second.statusCode, HttpStatus.notModified);
    expect(body, isEmpty);
  });

  test('everything else is left alone', () async {
    final (plain, wasm) = await get('/app.wasm');
    expect(plain.headers.value('content-encoding'), isNull);
    expect(wasm, original);
    final (script, js) = await get('/app.js', {'accept-encoding': 'gzip'});
    expect(script.headers.value('content-encoding'), isNull);
    expect(js, original);
  });
}
