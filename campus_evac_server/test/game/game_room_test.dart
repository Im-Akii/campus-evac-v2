import 'dart:convert';
import 'dart:math';

import 'package:campus_evac_server/src/game/game_room.dart';
import 'package:campus_evac_server/src/game/puzzles.dart';
import 'package:campus_evac_server/src/generated/protocol.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:test/test.dart';

const evacuee = 'evacuee-token';
const warden = 'warden-token';

GameRoom startedRoom([int seed = 1]) {
  final room = GameRoom('TEST', Random(seed))
    ..addSeat(evacuee)
    ..addSeat(warden)
    ..connect(evacuee)
    ..connect(warden)
    ..handle(evacuee, PlayerInput(type: InputType.start));
  expect(room.phase, GamePhase.playing);
  return room;
}

void answer(GameRoom room, String? option, {String token = evacuee}) =>
    room.handle(token, PlayerInput(type: InputType.answer, optionId: option));

PlayerInput moveTo(double x, double z) =>
    PlayerInput(type: InputType.move, x: x, z: z, yaw: 0);

/// Walks in small steps at a legal speed, passing time as it goes.
void walk(GameRoom room, List<(double, double)> route) {
  for (final (tx, tz) in route) {
    while (true) {
      final view = room.viewFor(evacuee);
      final dx = tx - view.evacueeX;
      final dz = tz - view.evacueeZ;
      final left = sqrt(dx * dx + dz * dz);
      if (left < 0.01 || room.phase != GamePhase.playing) break;
      final step = min(left, walkSpeed * 0.1);
      room
        ..tick(0.1)
        ..handle(
          evacuee,
          moveTo(
            view.evacueeX + dx / left * step,
            view.evacueeZ + dz / left * step,
          ),
        );
      final after = room.viewFor(evacuee);
      expect(
        after.evacueeX != view.evacueeX || after.evacueeZ != view.evacueeZ,
        isTrue,
        reason: 'stuck at ${view.evacueeX}, ${view.evacueeZ}',
      );
    }
  }
}

const toLibrary = [(0.0, 5.0), (2.2, 0.0), (2.2, -4.4)];
const toLab = [(4.0, 0.0), (9.0, 0.0), (17.5, 0.0)];
const toCafeteria = [(13.0, 0.0), (13.0, -8.0), (10.0, -13.0), (8.7, -14.8)];
const toYard = [(9.5, -12.0), (4.0, -12.0), (-4.0, -12.0)];

void main() {
  group('a full game', () {
    test('can be escaped by solving every room', () {
      final room = startedRoom();
      for (final route in [toLibrary, toLab, toCafeteria]) {
        walk(room, route);
        answer(room, room.answerForTesting);
      }
      walk(room, toYard);
      expect(room.phase, GamePhase.escaped);
      final result = room.viewFor(warden).result!;
      expect(result.escaped, isTrue);
      expect(result.puzzlesSolved, 3);
      expect(result.score, greaterThan(500));
    });

    test('fails when the evacuee never moves', () {
      final room = startedRoom();
      for (var i = 0; i < 5000 && room.phase == GamePhase.playing; i++) {
        room.tick(0.2);
      }
      expect(room.phase, GamePhase.failed);
      expect(room.viewFor(evacuee).result!.escaped, isFalse);
    });

    test('can be played again from the start', () {
      final room = startedRoom();
      while (room.phase == GamePhase.playing) {
        room.tick(1);
      }
      room.handle(warden, PlayerInput(type: InputType.playAgain));
      final view = room.viewFor(evacuee);
      expect(view.phase, GamePhase.lobby);
      expect(view.result, isNull);
      expect(view.evacueeZ, spawnZ);
      expect(view.air, fullAir);
    });
  });

  group('each player only gets their own clues', () {
    test('in every room, for many games', () {
      for (var seed = 0; seed < 60; seed++) {
        final room = startedRoom(seed);
        for (final route in [toLibrary, toLab, toCafeteria]) {
          walk(room, route);
          final mine = room.viewFor(evacuee);
          final theirs = room.viewFor(warden);
          expect(mine.warden, isNull);
          expect(theirs.evacuee, isNull);

          final evacueeJson = jsonEncode(mine.toJson());
          final wardenJson = jsonEncode(theirs.toJson());
          for (final key in [
            'staffDomains',
            'traffic',
            'entries',
            'sentKbps',
            'smokeByRoom',
          ]) {
            expect(evacueeJson, isNot(contains('"$key"')));
          }
          for (final key in [
            'emails',
            'computers',
            'badges',
            'walkTimes',
            'senderAddress',
            'screen',
          ]) {
            expect(wardenJson, isNot(contains('"$key"')));
          }
          for (final json in [evacueeJson, wardenJson]) {
            expect(json.toLowerCase(), isNot(contains('answerid')));
            expect(json, isNot(contains(evacuee)));
            expect(json, isNot(contains(warden)));
          }
          answer(room, room.answerForTesting);
        }
      }
    });

    test('the evacuee gets no clues away from the screen', () {
      final panel = startedRoom().viewFor(evacuee).evacuee!;
      expect(panel.atTerminal, isFalse);
      expect(panel.emails, isNull);
    });

    test('nobody gets clues in the lobby', () {
      final room = GameRoom('TEST', Random(1))
        ..addSeat(evacuee)
        ..addSeat(warden);
      expect(room.viewFor(evacuee).evacuee, isNull);
      expect(room.viewFor(warden).warden, isNull);
      expect(room.viewFor(warden).puzzleRoom, isNull);
    });
  });

  group('answers', () {
    test('a wrong one thickens the smoke, keeps the door shut and changes the '
        'clues', () {
      final room = startedRoom();
      walk(room, toLibrary);
      final puzzle = room.answerForTesting!;
      final before = room.viewFor(warden);
      final wrong = ['email-1', 'email-2', 'email-3'].firstWhere(
        (id) => id != puzzle,
      );
      answer(room, wrong);
      final after = room.viewFor(warden);
      expect(after.wrongAnswers, 1);
      expect(after.messageGood, isFalse);
      expect(after.openDoors, before.openDoors);
      expect(
        after.warden!.smokeByRoom['foyer'],
        greaterThan(before.warden!.smokeByRoom['foyer']!),
      );
      expect(
        after.warden!.staffDomains,
        isNot(before.warden!.staffDomains),
      );
    });

    test('only count from the evacuee, at the screen, for a real option', () {
      final room = startedRoom();
      answer(room, room.answerForTesting);
      expect(room.viewFor(evacuee).puzzlesSolved, 0);
      walk(room, toLibrary);
      answer(room, room.answerForTesting, token: warden);
      answer(room, 'not-an-option');
      answer(room, null);
      final view = room.viewFor(evacuee);
      expect(view.puzzlesSolved, 0);
      expect(view.wrongAnswers, 0);
      answer(room, room.answerForTesting);
      expect(room.viewFor(evacuee).puzzlesSolved, 1);
    });
  });

  group('the server does not trust reported positions', () {
    void expectRefused(GameRoom room, PlayerInput input, {String? token}) {
      final before = room.viewFor(evacuee);
      room.handle(token ?? evacuee, input);
      final after = room.viewFor(evacuee);
      expect(after.evacueeX, before.evacueeX);
      expect(after.evacueeZ, before.evacueeZ);
    }

    test('teleports, walls, bad numbers and the warden are refused', () {
      final room = startedRoom()..tick(1);
      final before = room.viewFor(evacuee).correctionId;
      expectRefused(room, moveTo(assemblyX, assemblyZ));
      expect(room.viewFor(evacuee).correctionId, greaterThan(before));
      expectRefused(room, moveTo(double.nan, 0));
      expectRefused(room, moveTo(double.infinity, 0));
      expectRefused(room, moveTo(0, 11.8), token: warden);
    });

    test('a locked door cannot be walked through', () {
      final room = startedRoom();
      walk(room, [(0.0, 5.0), (4.0, 0.0), (6.4, 0.0)]);
      room.tick(1);
      expectRefused(room, moveTo(7.6, 0));
    });

    test('an honest player is never pulled back, whatever they bump into', () {
      final random = Random(7);
      final open = {DoorId.foyerLibrary};
      var corrections = 0;
      var walked = 0.0;
      for (var game = 0; game < 40; game++) {
        final room = startedRoom(game);
        final started = room.viewFor(evacuee);
        var (x, z) = (started.evacueeX, started.evacueeZ);
        var angle = 0.0;
        for (var report = 0; report < 300; report++) {
          if (random.nextInt(8) == 0) angle = random.nextInt(16) * pi / 8;
          // The app moves every frame and reports ten times a second.
          for (var frame = 0; frame < 6; frame++) {
            const step = walkSpeed / 60;
            final next = slideMove(
              x,
              z,
              sin(angle) * step,
              -cos(angle) * step,
              open,
            );
            walked += (next.x - x).abs() + (next.z - z).abs();
            (x: x, z: z) = next;
          }
          room
            ..tick(0.1)
            ..handle(evacuee, moveTo(x, z));
          if (room.phase != GamePhase.playing) break;
          final view = room.viewFor(evacuee);
          if (view.correctionId != started.correctionId) {
            corrections++;
            break;
          }
        }
      }
      expect(walked, greaterThan(500));
      expect(corrections, 0);
    });

    test('many small moves cannot beat the speed limit', () {
      final room = startedRoom();
      for (var i = 0; i < 200; i++) {
        final view = room.viewFor(evacuee);
        room.handle(evacuee, moveTo(0, view.evacueeZ - 0.25));
      }
      expect(room.viewFor(evacuee).evacueeZ, greaterThan(spawnZ - 2));
    });
  });

  group('a dropped connection', () {
    test('stops the clock, then carries on after a quick rejoin', () {
      final room = startedRoom()..tick(5);
      final left = room.viewFor(evacuee).secondsLeft;
      room
        ..disconnect(warden)
        ..tick(4);
      expect(room.phase, GamePhase.paused);
      expect(room.viewFor(evacuee).rejoinSecondsLeft, closeTo(6, 0.01));
      expect(room.viewFor(evacuee).secondsLeft, left);
      room.connect(warden);
      expect(room.phase, GamePhase.playing);
      expect(room.viewFor(warden).rejoinSecondsLeft, isNull);
    });

    test('ends the game after $rejoinSeconds seconds', () {
      final room = startedRoom()
        ..disconnect(warden)
        ..tick(rejoinSeconds + 0.1);
      expect(room.phase, GamePhase.failed);
    });
  });

  group('the lobby', () {
    test('needs two connected players to start', () {
      final room = GameRoom('TEST', Random(1))
        ..addSeat(evacuee)
        ..connect(evacuee)
        ..handle(evacuee, PlayerInput(type: InputType.start));
      expect(room.phase, GamePhase.lobby);
    });

    test('refuses a third player and strangers', () {
      final room = startedRoom();
      expect(() => room.addSeat('third'), throwsA(isA<GameException>()));
      expect(() => room.viewFor('third'), throwsA(isA<GameException>()));
    });

    test('gives out opposite roles and can swap them', () {
      final room = GameRoom('TEST', Random(1))
        ..addSeat('a', preferred: PlayerRole.warden)
        ..addSeat('b', preferred: PlayerRole.warden);
      expect(room.viewFor('a').role, PlayerRole.warden);
      expect(room.viewFor('b').role, PlayerRole.evacuee);
      room.handle('b', PlayerInput(type: InputType.swapRoles));
      expect(room.viewFor('a').role, PlayerRole.evacuee);
    });
  });

  test('every room on the route has a puzzle and a door to open', () {
    for (final id in puzzleOrder) {
      expect(terminalIn(id), isNotNull);
      expect(Puzzle.create(id, Random(1)).room, id);
    }
  });
}
