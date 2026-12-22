import 'package:serverpod/serverpod.dart';

/// The same configuration without a database. Rooms live in memory only, but
/// Serverpod Cloud connects a database to the project anyway. With it, every
/// start would spend seconds on tables this game does not have, while a player
/// waits for the server to wake up.
ServerpodConfig withoutDatabase(ServerpodConfig config) {
  if (config.database == null) return config;
  // Its copyWith cannot take anything away.
  return ServerpodConfig(
    apiServer: config.apiServer,
    runMode: config.runMode,
    serverId: config.serverId,
    role: config.role,
    loggingMode: config.loggingMode,
    maxRequestSize: config.maxRequestSize,
    webServer: config.webServer,
    redis: config.redis,
    serviceSecret: config.serviceSecret,
    healthCheckSecrets: config.healthCheckSecrets,
    sessionLogs: config.sessionLogs.copyWith(persistentEnabled: false),
    healthCheckInterval: config.healthCheckInterval,
    experimentalDiagnosticHandlerTimeout:
        config.experimentalDiagnosticHandlerTimeout,
    futureCall: config.futureCall,
    futureCallExecutionEnabled: config.futureCallExecutionEnabled,
    validateHeaders: config.validateHeaders,
    httpAdapter: config.httpAdapter,
    websocketPingInterval: config.websocketPingInterval,
    allowedOrigins: config.allowedOrigins,
    authCookie: config.authCookie,
  );
}
