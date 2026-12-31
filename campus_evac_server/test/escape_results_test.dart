import 'dart:convert';
import 'dart:io';

import 'package:campus_evac_server/src/escape_results.dart';
import 'package:campus_evac_server/src/generated/protocol.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:test/test.dart';

import 'game/team.dart';

void main() {
  final escape = GameResult(
    escaped: true,
    headline: 'You both made it',
    detail: '',
    secondsUsed: 161,
    roomsSecured: 4,
    wrongChoices: 0,
    air: 90,
    score: 1000,
    grade: 'S',
    scoreParts: [],
    incidents: [],
  );

  group('a game', () {
    test('tells about its escape once', () {
      final heard = <(Level, GameResult)>[];
      final team = Team.started();
      team.room.onEscape = (level, result) => heard.add((level, result));
      while (team.inside.step != MissionStep.evacuate) {
        team.solve();
      }
      expect(heard, isEmpty);
      team.goToAssemblyPoint();
      team.wait(5);

      expect(team.inside.phase, GamePhase.escaped);
      final (level, result) = heard.single;
      expect(level, Level.lockdown);
      expect(result.escaped, isTrue);
      expect(result.score, team.inside.result!.score);
    });

    test('says nothing when the team does not get out', () {
      final heard = <GameResult>[];
      final team = Team.second();
      team.room.onEscape = (_, result) => heard.add(result);
      team.wait(Level.lockdown.seconds + 1);
      expect(team.inside.phase, GamePhase.failed);
      expect(heard, isEmpty);
    });
  });

  test('the message holds the result and nothing else', () {
    expect(EscapeResults.messageFor(Level.fightBack, escape), {
      'level': 3,
      'levelName': 'Fight Back',
      'seconds': 161,
      'score': 1000,
      'grade': 'S',
      'wrongChoices': 0,
    });
  });

  group('the settings', () {
    late List<String> problems;
    setUp(() => problems = []);

    EscapeResults? withSettings(String? address, String? key) =>
        EscapeResults.configured(
          (name) => {
            EscapeResults.addressName: address,
            EscapeResults.keyName: key,
          }[name],
          onProblem: problems.add,
        );

    test('nothing is sent, and nothing is wrong, without them', () {
      expect(withSettings(null, null), isNull);
      expect(problems, isEmpty);
    });

    test('a line break at the end does no harm', () {
      final results = withSettings('https://n8n.test/webhook/a\r\n', 'key\n');
      expect(results!.address, Uri.parse('https://n8n.test/webhook/a'));
      expect(problems, isEmpty);
    });

    test('bad ones are reported without repeating them', () {
      for (final (address, key) in [
        ('https://n8n.test/webhook/a', null),
        (null, 'secret-key'),
        ('http://n8n.test/webhook/a', 'secret-key'),
        ('n8n.test/webhook/a', 'secret-key'),
        ('https://', 'secret-key'),
      ]) {
        problems.clear();
        expect(withSettings(address, key), isNull, reason: '$address');
        expect(problems.single, isNot(contains('secret-key')));
        expect(problems.single, isNot(contains('n8n.test')));
      }
    });
  });

  group('sending', () {
    late HttpServer n8n;
    late List<String> problems;
    late EscapeResults results;

    setUp(() async {
      problems = [];
      n8n = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => n8n.close(force: true));
      results = EscapeResults(
        Uri.parse('http://127.0.0.1:${n8n.port}/webhook/a'),
        'secret-key',
        onProblem: problems.add,
        patience: const Duration(milliseconds: 500),
      );
    });

    test('n8n gets the escape with the key', () async {
      final got = n8n.first.then((request) async {
        final body = await utf8.decodeStream(request);
        await request.response.close();
        return (request, body);
      });
      await results.send(Level.fightBack, escape);
      final (request, body) = await got;
      expect(request.method, 'POST');
      expect(request.uri.path, '/webhook/a');
      expect(request.headers.value(EscapeResults.keyHeader), 'secret-key');
      expect(request.headers.contentType!.mimeType, 'application/json');
      expect(
        jsonDecode(body),
        EscapeResults.messageFor(Level.fightBack, escape),
      );
      expect(problems, isEmpty);
    });

    test('a refusal is reported', () async {
      n8n.listen((request) {
        request.response.statusCode = 403;
        request.response.close();
      });
      await results.send(Level.lockdown, escape);
      expect(problems.single, contains('403'));
    });

    test('silence is given up on', () async {
      n8n.listen((_) {});
      await results.send(Level.lockdown, escape);
      expect(problems.single, contains('TimeoutException'));
    });

    test('nobody there is reported, without the address', () async {
      await n8n.close(force: true);
      // Windows takes two seconds to find out.
      final patient = EscapeResults(
        results.address,
        'secret-key',
        onProblem: problems.add,
      );
      await patient.send(Level.lockdown, escape);
      expect(problems.single, contains('SocketException'));
      expect(problems.single, isNot(contains('127.0.0.1')));
    });
  });
}
