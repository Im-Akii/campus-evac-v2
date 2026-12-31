import 'dart:async';
import 'dart:io';

import 'src/cache_busting.dart';
import 'src/escape_results.dart';
import 'src/game/room_manager.dart';
import 'src/generated/serverpod.dart';
import 'src/memory_only.dart';
import 'src/web/cache_start.dart';
import 'src/web/compress_wasm.dart';
import 'src/web/routes/app_config_route.dart';

/// The starting point of the Serverpod server.
void run(List<String> args) async {
  // Initialize Serverpod. The generated Serverpod class is already connected
  // with your project's generated code.
  final pod = Serverpod(args, configOverride: withoutDatabase);

  // Serve all files in the web/static relative directory under /web.
  // These are used by the default web page.
  pod.webServer.addRoute(
    StaticRoute.withCacheBusting(cacheBustingConfig),
    cacheBustingConfig.mountPrefix,
  );

  // Setup the app config route.
  // We build this configuration based on the servers api url and serve it to
  // the flutter app.
  pod.webServer.addRoute(
    AppConfigRoute(apiConfig: pod.config.apiServer),
    '/assets/assets/config.json',
  );

  // Checks if the flutter web app has been built and serves it if it has.
  final appDir = Directory(Uri(path: 'web/app').toFilePath());
  if (appDir.existsSync()) {
    // Serve the flutter web app under /.
    pod.webServer.addMiddleware(CompressWasm().call, '/');
    pod.webServer.addMiddleware(
      const CacheStart({'/', '/assets/assets/config.json'}).call,
      '/',
    );
    pod.webServer.addRoute(
      // The app is built with --wasm, because it draws more frames than the
      // JavaScript version, which browsers without support for it get. These
      // headers let it draw on a thread of its own.
      FlutterRoute(appDir, enableWasmHeaders: true),
      '/',
    );
  } else {
    // If the flutter web app has not been built, serve the build app page.
    final defaultRoute = StaticRoute.file(
      File(
        Uri(path: 'web/pages/build_flutter_app.html').toFilePath(),
      ),
    );

    pod.webServer.addMiddleware(
      FallbackMiddleware(
        fallback: defaultRoute,
        on: (response) => response.statusCode == 404,
      ).call,
      '/',
    );

    pod.webServer.addRoute(
      defaultRoute,
      '/**',
    );
  }

  // Start the server.
  await pod.start();

  // Escapes go to Discord, if this server knows where to send them.
  void log(String message, LogLevel level) => unawaited(
    pod.withSession((session) async => session.log(message, level: level)),
  );
  final results = EscapeResults.configured(
    pod.getPassword,
    onProblem: (problem) => log(problem, LogLevel.warning),
  );
  if (results != null) {
    log('Escapes are sent to n8n.', LogLevel.info);
    RoomManager.instance.onEscape = (level, result) =>
        unawaited(results.send(level, result));
  }
}
