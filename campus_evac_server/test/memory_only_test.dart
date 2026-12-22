import 'package:campus_evac_server/src/memory_only.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

void main() {
  ServerConfig listening(int port) => ServerConfig(
    port: port,
    publicHost: 'game.test',
    publicPort: 443,
    publicScheme: 'https',
  );

  test('a database that the host connects is left alone', () {
    final given = ServerpodConfig(
      apiServer: listening(8080),
      webServer: listening(8082),
      runMode: 'production',
      serverId: 'one',
      applyMigrations: true,
      maxRequestSize: 1000,
      serviceSecret: 'secret',
      sessionLogs: SessionLogConfig.buildDefault(
        databaseEnabled: true,
        runMode: 'production',
      ).copyWith(consoleEnabled: true),
      database: PostgresDatabaseConfig(
        host: 'database.test',
        port: 5432,
        user: 'user',
        password: 'password',
        name: 'game',
      ),
    );
    final used = withoutDatabase(given);

    expect(used.database, isNull);
    expect(used.applyMigrations, isFalse);
    expect(used.sessionLogs.persistentEnabled, isFalse);
    // The rest stays as it was.
    expect(used.sessionLogs.consoleEnabled, isTrue);
    expect(used.apiServer, given.apiServer);
    expect(used.webServer, given.webServer);
    expect(used.runMode, 'production');
    expect(used.serverId, 'one');
    expect(used.maxRequestSize, 1000);
    expect(used.serviceSecret, 'secret');
  });

  test('without a database nothing changes', () {
    final given = ServerpodConfig(apiServer: listening(8080));
    expect(withoutDatabase(given), same(given));
  });
}
