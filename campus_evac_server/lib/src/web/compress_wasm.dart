import 'dart:io';
import 'dart:typed_data';

import 'package:serverpod/serverpod.dart';

/// Sends WebAssembly compressed, which makes the largest file of the app 60%
/// smaller. The hosting in front of this server does that only for text.
///
/// It uses deflate, because that hosting asks for gzip by itself and unpacks it
/// before it reaches the player. Every browser that runs WebAssembly reads both.
class CompressWasm extends MiddlewareObject {
  /// Compressed files by path, and the version of the file they were made from.
  final Map<String, (ETagHeader? version, Uint8List bytes)> _ready = {};

  @override
  Handler call(Handler next) => (request) async {
    final result = await next(request);
    if (result is! Response ||
        result.statusCode != HttpStatus.ok ||
        request.method != Method.get ||
        !request.url.path.endsWith('.wasm') ||
        !_acceptsCompression(request)) {
      return result;
    }
    final version = result.headers.etag;
    var ready = _ready[request.url.path];
    if (ready == null || ready.$1 != version) {
      final whole = BytesBuilder(copy: false);
      await result.body.read().forEach(whole.add);
      ready = (version, Uint8List.fromList(zlib.encode(whole.takeBytes())));
      _ready[request.url.path] = ready;
    }
    return result.copyWith(
      body: Body(bytes: ready.$2, bodyType: result.body.bodyType),
      headers: result.headers.transform((headers) {
        headers
          ..contentEncoding = ContentEncodingHeader.encodings([
            ContentEncoding.deflate,
          ])
          ..vary = VaryHeader.headers(fields: ['accept-encoding'])
          // Parts of the compressed file are not on offer.
          ..acceptRanges = null;
      }),
    );
  };

  static bool _acceptsCompression(Request request) =>
      request.headers.acceptEncoding?.encodings.any(
        (encoding) =>
            const {'gzip', 'deflate'}.contains(encoding.encoding) &&
            encoding.quality != 0,
      ) ??
      false;
}
