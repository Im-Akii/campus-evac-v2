import 'dart:io';

import 'package:serverpod/serverpod.dart';

/// Lets the hosting in front of this server keep the few answers that the app
/// needs before it shows its menu. It keeps the app's files already.
///
/// The server sleeps while nobody plays, and takes a while to wake up. Without
/// this, the first visitor looks at an empty window until it has. With it, they
/// see the game load while the start page wakes the server.
///
/// Browsers still ask for a newer version on every visit, and every deploy
/// clears the copies.
class CacheStart extends MiddlewareObject {
  const CacheStart(this.paths);

  final Set<String> paths;

  @override
  Handler call(Handler next) => (request) async {
    final result = await next(request);
    if (result is! Response ||
        !const {
          HttpStatus.ok,
          HttpStatus.notModified,
        }.contains(result.statusCode) ||
        !paths.contains(request.url.path)) {
      return result;
    }
    return result.copyWith(
      headers: result.headers.transform(
        (headers) => headers.cacheControl = CacheControlHeader(
          publicCache: true,
          maxAge: 0,
          sMaxAge: const Duration(days: 30).inSeconds,
        ),
      ),
    );
  };
}
