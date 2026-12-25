import 'dart:math';

import 'package:campus_evac_server/src/game/game_room.dart';
import 'package:campus_evac_server/src/generated/protocol.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:test/test.dart';

import 'team.dart';

const incidents = [RoomId.library, RoomId.lab, RoomId.cafeteria];

/// What the evacuee has to use in the room being worked on.
Device room(Team team) => team.room.missionForTesting.deviceFor(team.answer);

void main() {
  group('a full game', () {
    for (final level in Level.values) {
      test('can be escaped on ${level.label}', () {
        for (var seed = 0; seed < 10; seed++) {
          final team = Team.started(seed: seed, level: level);
          for (final room in team.plan) {
            expect(team.mission, room);
            team.solve();
          }
          expect(team.inside.step, MissionStep.evacuate);
          team.goToAssemblyPoint();
          expect(team.room.phase, GamePhase.escaped);

          final result = team.desk.result!;
          expect(result.escaped, isTrue);
          expect(result.roomsSecured, level.incidents);
          expect(result.wrongChoices, 0);
          expect(result.incidents.every((i) => i.contained), isTrue);
          expect(result.score, inInclusiveRange(900, 1000));
          expect(
            result.score,
            result.scoreParts.fold(0, (sum, part) => sum + part.points),
          );
          expect(
            result.scoreParts.fold(0, (sum, part) => sum + part.outOf),
            1000,
          );
          // Both players get the same results.
          expect(team.inside.result!.toJson(), result.toJson());
        }
      });
    }

    test('runs out of time, or of air, for a team that does nothing', () {
      final slow = Team.at(RoomId.library);
      // Clean air to stand in, so only the clock can end this.
      final still = Team.at(RoomId.yard)..solve();
      still
        ..goToRoom(RoomId.yard)
        ..wait(Level.lockdown.seconds);
      expect(still.room.phase, GamePhase.failed);
      expect(still.inside.result!.headline, 'Out of time');
      expect(still.inside.result!.roomsSecured, 3);

      slow.wait(Level.lockdown.seconds);
      expect(slow.room.phase, GamePhase.failed);
      expect(slow.inside.result!.headline, 'Out of air');
      expect(slow.inside.result!.escaped, isFalse);
      expect(slow.inside.result!.score, 0);
    });

    test('can be played again from the start, with new evidence', () {
      final team = Team.at(RoomId.lab)..wait(Level.lockdown.seconds);
      expect(team.room.phase, GamePhase.failed);
      expect(team.act(Team.warden, InputType.playAgain), isTrue);
      final view = team.inside;
      expect(view.phase, GamePhase.lobby);
      expect(view.result, isNull);
      expect(view.notice, isNull);
      expect(view.openDoors, isEmpty);
      expect(view.air, fullAir);
      expect((view.evacueeX, view.evacueeZ), (spawnX, spawnZ));
      expect(view.roomsSecured, 0);
      expect(view.isolatedComputer, isNull);
      team.act(Team.evacuee, InputType.start);
      expect(team.inside.step, MissionStep.takeCard);
      expect(team.inside.clockRunning, isFalse);
    });
  });

  group('the tutorial', () {
    test('has no clock, smoke or air loss until its door opens', () {
      final team = Team.started()..wait(300);
      expect(team.room.phase, GamePhase.playing);
      expect(team.inside.clockRunning, isFalse);
      expect(team.inside.secondsLeft, Level.lockdown.seconds);
      expect(team.inside.air, fullAir);
      expect(team.inside.smokeByRoom, isEmpty);

      team.solve();
      expect(team.inside.clockRunning, isTrue);
      expect(team.inside.openDoors, [
        DoorId.hallWest.name,
        DoorId.library.name,
      ]);
      final left = team.inside.secondsLeft;
      team.wait(10);
      expect(team.inside.secondsLeft, closeTo(left - 10, 0.01));
    });

    test('goes card, reader, warden, in that order', () {
      final team = Team.started();
      // Nothing is within reach at the start.
      expect(team.act(Team.evacuee, InputType.takeCard), isFalse);
      expect(team.act(Team.evacuee, InputType.choose, team.answer), isFalse);
      expect(team.act(Team.warden, InputType.authorize, team.answer), isFalse);
      expect(team.inside.evacuee!.cardId, isNull);

      // The reader does nothing without the card.
      team.goTo(deviceOf(DeviceKind.cardReader));
      expect(team.act(Team.evacuee, InputType.choose, team.answer), isFalse);

      team.goTo(deviceOf(DeviceKind.accessCard));
      expect(team.act(Team.evacuee, InputType.takeCard), isTrue);
      expect(team.inside.evacuee!.cardId, team.answer);
      expect(team.act(Team.warden, InputType.authorize, team.answer), isFalse);

      team.choose(team.answer);
      expect(team.inside.openDoors, isEmpty);
      expect(team.act(Team.warden, InputType.authorize, team.answer), isTrue);
      expect(team.inside.openDoors, isNotEmpty);
    });

    test('does not punish a wrong card', () {
      final team = Team.started()
        ..goTo(deviceOf(DeviceKind.accessCard))
        ..act(Team.evacuee, InputType.takeCard);
      team.choose(team.answer);
      expect(
        team.act(Team.warden, InputType.authorize, team.wrongTarget),
        isTrue,
      );
      expect(team.desk.wrongChoices, 0);
      expect(team.desk.notice!.good, isFalse);
      expect(team.desk.openDoors, isEmpty);
      // The card is still on the reader.
      expect(team.desk.step, MissionStep.authorize);
      expect(team.act(Team.warden, InputType.authorize, team.answer), isTrue);
    });
  });

  group('every room needs both players', () {
    for (final id in [RoomId.foyer, ...incidents, RoomId.yard]) {
      test('${id.label}: neither can open it alone', () {
        final alone = Team.at(id);
        if (id == RoomId.foyer) {
          alone
            ..goTo(deviceOf(DeviceKind.accessCard))
            ..act(Team.evacuee, InputType.takeCard);
        }
        final open = alone.inside.openDoors.length;

        // The warden cannot go first, whatever they pick.
        for (final target in alone.targets) {
          expect(alone.act(Team.warden, InputType.authorize, target), isFalse);
          alone.wait(1);
        }
        // The evacuee can act on everything and still not open the door.
        for (final target in alone.targets) {
          alone.choose(target);
          expect(alone.inside.evacuee!.chosen, target);
        }
        expect(alone.inside.openDoors.length, open);
        expect(alone.inside.step, MissionStep.authorize);
      });
    }

    test('and nobody can do the other one\'s part', () {
      final team = Team.at(RoomId.library);
      final before = team.inside.toJson();
      expect(team.act(Team.warden, InputType.choose, team.answer), isFalse);
      expect(team.act(Team.warden, InputType.takeCard), isFalse);
      team.goTo(deviceOf(DeviceKind.mailTerminal));
      team.act(Team.evacuee, InputType.choose, team.answer);
      expect(team.act(Team.evacuee, InputType.authorize, team.answer), isFalse);
      expect(team.act(Team.evacuee, InputType.mark, 'Mail terminal'), isFalse);
      expect(team.inside.openDoors, before['openDoors']);
    });
  });

  group('choosing', () {
    for (final id in incidents) {
      test('${id.label}: a shared mistake costs smoke, not the evidence', () {
        final team = Team.at(id);
        final clues = team.desk.warden!.toJson();
        final open = team.desk.openDoors;
        final wrong = team.wrongTarget;
        team.choose(wrong);
        final left = team.inside.secondsLeft;
        expect(team.act(Team.warden, InputType.authorize, wrong), isTrue);

        final after = team.desk;
        expect(after.wrongChoices, 1);
        expect(after.notice!.good, isFalse);
        expect(after.openDoors, open);
        expect(after.secondsLeft, left);
        // The same puzzle, with both players having to act again.
        expect(after.warden!.toJson(), clues);
        expect(after.step, MissionStep.investigate);
        expect(team.inside.evacuee!.chosen, isNull);
        expect(team.act(Team.warden, InputType.authorize, wrong), isFalse);
        expect(team.desk.wrongChoices, 1);

        // A team that disagreed instead has less smoke a while later.
        double smokeOf(Team team) => (team..wait(125)).desk.smokeByRoom.values
            .fold(0, (sum, thickness) => sum + thickness);
        final other = Team.at(id)
          ..choose(wrong)
          ..act(Team.warden, InputType.authorize, team.answer);
        expect(smokeOf(team), greaterThan(smokeOf(other)));

        team.solve();
        expect(team.desk.openDoors.length, greaterThanOrEqualTo(open.length));
      });

      test('${id.label}: two different choices cost nothing but a retry', () {
        final team = Team.at(id);
        final wrong = team.wrongTarget;
        for (final (chosen, authorized) in [
          (team.answer, wrong),
          (wrong, team.answer),
        ]) {
          team.choose(chosen);
          expect(
            team.act(Team.warden, InputType.authorize, authorized),
            isTrue,
          );
          final view = team.desk;
          expect(view.wrongChoices, 0);
          expect(view.step, MissionStep.investigate);
          // It must not tell them which of the two was right.
          for (final target in team.targets) {
            expect(
              '${view.notice!.title} ${view.notice!.text}',
              isNot(contains(target)),
            );
          }
        }
      });
    }

    test('the evacuee may change their mind before the warden decides', () {
      final team = Team.at(RoomId.lab);
      team
        ..choose(team.wrongTarget)
        ..choose(team.answer);
      expect(team.act(Team.warden, InputType.authorize, team.answer), isTrue);
      expect(team.desk.wrongChoices, 0);
      expect(team.desk.isolatedComputer, team.answer);
    });

    test('needs a real target, close by, in the room being worked on', () {
      final team = Team.at(RoomId.lab);
      final answer = team.answer;
      expect(team.act(Team.evacuee, InputType.choose, answer), isFalse);
      team.goTo(deviceById(answer)!);
      expect(team.act(Team.evacuee, InputType.choose), isFalse);
      expect(team.act(Team.evacuee, InputType.choose, 'PC-99'), isFalse);
      // The other computers are out of reach from here.
      expect(
        team.act(Team.evacuee, InputType.choose, team.wrongTarget),
        isFalse,
      );
      team.wait(1);
      expect(team.act(Team.evacuee, InputType.choose, answer), isTrue);
      expect(team.act(Team.warden, InputType.authorize, 'PC-99'), isFalse);
      expect(team.act(Team.warden, InputType.authorize), isFalse);
      expect(team.desk.step, MissionStep.authorize);
    });

    test('a repeated, old or unnumbered action does nothing', () {
      final team = Team.at(RoomId.library);
      final wrong = team.wrongTarget;
      team.choose(wrong);
      final last = team.desk.lastAction;
      PlayerInput authorize(int? number) => PlayerInput(
        type: InputType.authorize,
        target: wrong,
        action: number,
      );
      expect(team.room.handle(Team.warden, authorize(null)), isFalse);
      expect(team.room.handle(Team.warden, authorize(last)), isFalse);
      expect(team.room.handle(Team.warden, authorize(last - 1)), isFalse);
      expect(team.desk.wrongChoices, 0);
      expect(team.room.handle(Team.warden, authorize(last + 1)), isTrue);
      expect(team.room.handle(Team.warden, authorize(last + 1)), isFalse);
      expect(team.desk.wrongChoices, 1);
    });

    test('a flood of actions is cut off, and time restores it', () {
      final team = Team.at(RoomId.lab)..wait(5);
      final allowed = [
        for (var i = 0; i < 50; i++)
          team.act(Team.warden, InputType.mark, 'PC-01'),
      ].where((ok) => ok).length;
      expect(allowed, lessThan(10));
      team.wait(1);
      expect(team.act(Team.warden, InputType.mark, 'PC-01'), isTrue);
    });
  });

  group('each player only gets their own evidence', () {
    // Everything that may ever be sent, so that a new field has to be added
    // here on purpose.
    final common = {
      '__className__',
      'code',
      'heading',
      'role',
      'phase',
      'levelName',
      'partnerJoined',
      'partnerConnected', 'rejoinSecondsLeft', 'lastAction', 'clockRunning',
      'secondsLeft',
      'air',
      'smokeByRoom',
      'openDoors',
      'evacueeX',
      'evacueeZ',
      'evacueeFloor',
      'evacueeYaw', 'correctionId', 'mission', 'step', 'objective', 'hint',
      'hintsLeft', 'roomsSecured', 'wrongChoices', 'marks', 'cardTaken',
      'isolatedComputer',
      'notice',
      'result',
      'poweredZone',
      'powerIn',
      'stairs',
      // Inside a notice, and the rooms smoke is listed for.
      'id', 'good', 'title', 'text',
      for (final room in RoomId.values) room.name,
      // What the players wrote themselves. The server adds nothing to it.
      'messages', 'mine',
    };
    const forEvacuee = {
      'evacuee',
      'cardId',
      'chosen',
      'emails',
      'senderName',
      'senderAddress',
      'subject',
      'preview',
      'computers',
      'activity',
      'badges',
      'holder',
      'job',
      'routes',
      'from',
      'to',
      'seconds',
      'drives',
      'made',
      'isComplete',
      'duties',
      'person',
      'needs',
      'announcements',
      'phone',
      'networks',
      'name',
      'gateCode',
      'suspects',
      'cleared',
    };
    const forWarden = {
      'warden',
      'targets',
      'cards',
      'issuedTo',
      'trustedDomains',
      'traffic',
      'megabytes',
      'sightings',
      'badge',
      'place',
      'time',
      'second',
      'attackBegan',
      'accounts',
      'person',
      'allowed',
      'contacts',
      'phone',
      'isOnDuty',
      'accessPoints',
      'suspects',
      'cleared',
      'fakeMessage',
    };

    /// Every key and every piece of text in a message.
    (Set<String>, Set<String>) contents(Object? json) {
      final keys = <String>{};
      final texts = <String>{};
      void visit(Object? value) {
        if (value is Map) {
          for (final entry in value.entries) {
            keys.add('${entry.key}');
            visit(entry.value);
          }
        } else if (value is Iterable) {
          value.forEach(visit);
        } else if (value != null) {
          texts.add('$value');
        }
      }

      visit(json);
      return (keys, texts);
    }

    test('in every room and step, for many games', () {
      for (var seed = 0; seed < 25; seed++) {
        for (final level in Level.values) {
          final team = Team.started(seed: seed, level: level);

          void check() {
            final (insideKeys, insideTexts) = contents(team.inside.toJson());
            final (deskKeys, deskTexts) = contents(team.desk.toJson());
            expect(insideKeys.difference({...common, ...forEvacuee}), isEmpty);
            expect(deskKeys.difference({...common, ...forWarden}), isEmpty);
            for (final texts in [insideTexts, deskTexts]) {
              expect(texts, isNot(contains(Team.evacuee)));
              expect(texts, isNot(contains(Team.warden)));
            }
            // The warden is told that something was chosen, never what.
            expect(deskKeys, isNot(contains('chosen')));
          }

          for (final room in team.plan) {
            check();
            if (room == RoomId.foyer) {
              team
                ..goTo(deviceOf(DeviceKind.accessCard))
                ..act(Team.evacuee, InputType.takeCard);
              check();
            }
            // Every device in the room, one after the other.
            for (final device in devicesFor(room)) {
              team
                ..goTo(device)
                ..light(device.room);
              check();
            }
            team.act(Team.evacuee, InputType.askHint);
            check();
            team.choose(team.answer);
            check();
            team.act(Team.warden, InputType.authorize, team.answer);
            check();
            team.wait(securedSeconds + 0.1);
          }
        }
      }
    });

    test('the evacuee sees nothing of a device from far away', () {
      final team = Team.at(RoomId.lab)..goToRoom(RoomId.library);
      expect(team.inside.evacuee!.computers, isNull);
      team.goTo(deviceById('PC-04')!);
      final shown = team.inside.evacuee!.computers!.map((pc) => pc.id);
      expect(shown, contains('PC-04'));
      expect(shown, isNot(contains('PC-01')));
      expect(shown, isNot(contains('PC-03')));
    });

    test('the warden is not told which target the evacuee chose', () {
      final views = <String>{};
      for (final pick in [0, 1, 2]) {
        final team = Team.at(RoomId.library);
        team
          ..goTo(deviceOf(DeviceKind.mailTerminal))
          ..act(Team.evacuee, InputType.choose, team.targets[pick]);
        views.add('${team.desk.toJson()}');
      }
      expect(views.length, 1);
    });

    test('hints explain the method and never the answer', () {
      for (var seed = 0; seed < 30; seed++) {
        final team = Team.at(RoomId.library, seed: seed);
        for (final id in incidents) {
          expect(team.mission, id);
          final secrets = [
            ...team.targets,
            ...?team.desk.warden!.trustedDomains,
            ...?team.desk.warden!.sightings?.map((event) => event.place),
          ];
          for (final step in ['investigate', 'authorize']) {
            for (var asked = 0; asked < 2; asked++) {
              team.act(Team.warden, InputType.askHint);
              for (final view in [team.inside, team.desk]) {
                expect(view.hint, isNotNull);
                for (final secret in secrets) {
                  expect(
                    '${view.hint} ${view.objective}',
                    isNot(contains(secret)),
                    reason: '$id $step',
                  );
                }
              }
            }
            if (step == 'investigate') team.choose(team.answer);
          }
          team
            ..act(Team.warden, InputType.authorize, team.answer)
            ..wait(securedSeconds + 0.1);
        }
      }
    });

    test('nobody gets anything in the lobby', () {
      final team = Team();
      expect(team.inside.evacuee, isNull);
      expect(team.desk.warden, isNull);
      expect(team.desk.objective, isEmpty);
    });
  });

  group('marks', () {
    test('show the evacuee two devices at most, and can be taken away', () {
      final team = Team.at(RoomId.lab);
      expect(team.act(Team.warden, InputType.mark, 'PC-01'), isTrue);
      expect(team.act(Team.warden, InputType.mark, 'PC-02'), isTrue);
      expect(team.inside.marks, ['PC-01', 'PC-02']);
      team.act(Team.warden, InputType.mark, 'PC-03');
      expect(team.inside.marks, ['PC-02', 'PC-03']);
      team.act(Team.warden, InputType.mark, 'PC-02');
      expect(team.inside.marks, ['PC-03']);
    });

    test('only work on devices of the room being worked on', () {
      final team = Team.at(RoomId.lab);
      for (final id in ['Mail terminal', 'Badge terminal', 'Nowhere', null]) {
        expect(team.act(Team.warden, InputType.mark, id), isFalse);
      }
      expect(team.inside.marks, isEmpty);
    });

    test('are gone once the room is secured', () {
      final team = Team.at(RoomId.library)
        ..act(Team.warden, InputType.mark, 'Mail terminal');
      team.solve();
      expect(team.inside.marks, isEmpty);
    });

    test('say nothing about whether a computer is the right one', () {
      final team = Team.at(RoomId.lab);
      for (final id in team.targets) {
        final before = team.inside.toJson()..remove('marks');
        expect(team.act(Team.warden, InputType.mark, id), isTrue);
        final after = team.inside.toJson()..remove('marks');
        expect(after, before);
        team.wait(0.5);
        team.act(Team.warden, InputType.mark, id);
      }
    });
  });

  group('hints', () {
    test('come by themselves on the first level', () {
      final team = Team.at(RoomId.library)
        ..goTo(deviceOf(DeviceKind.mailTerminal));
      final wait = Level.lockdown.autoHintSeconds!;
      expect(team.inside.hint, isNull);
      team.wait(wait + 0.2);
      final first = team.inside.hint;
      expect(first, isNotNull);
      expect(team.desk.hint, isNot(first));
      team.wait(wait + 0.2);
      expect(team.inside.hint, isNot(first));
    });

    test('hold off while the evacuee is getting somewhere', () {
      final team = Team.at(RoomId.lab)..wait(15);
      team
        ..goTo(deviceById('PC-01')!)
        ..wait(15);
      expect(team.inside.hint, isNull);
    });

    test('have to be asked for on the harder levels', () {
      final team = Team.second(level: Level.blackout)..wait(40);
      expect(team.inside.hint, isNull);
      expect(team.inside.hintsLeft, isNull);
      expect(team.act(Team.evacuee, InputType.askHint), isTrue);
      expect(team.inside.hint, isNotNull);
    });

    test('are limited on the last level', () {
      final team = Team.second(level: Level.fightBack);
      final limit = Level.fightBack.hintLimit!;
      for (var i = 0; i < limit; i++) {
        expect(team.inside.hintsLeft, limit - i);
        expect(team.act(Team.warden, InputType.askHint), isTrue);
        // Two in a row is all there is to say about one step.
        if (i == 1) team.choose(team.answer);
      }
      expect(team.inside.hintsLeft, 0);
      team.solve();
      expect(team.act(Team.warden, InputType.askHint), isFalse);
      expect(team.desk.hint, isNull);
    });
  });

  group('the server does not trust reported positions', () {
    void expectRefused(GameRoom room, PlayerInput input, {String? token}) {
      final before = room.viewFor(Team.evacuee);
      expect(room.handle(token ?? Team.evacuee, input), isFalse);
      final after = room.viewFor(Team.evacuee);
      expect(after.evacueeX, before.evacueeX);
      expect(after.evacueeZ, before.evacueeZ);
    }

    PlayerInput moveTo(double x, double z, {int floor = 0}) =>
        PlayerInput(type: InputType.move, x: x, z: z, floor: floor, yaw: 0);

    test('teleports, walls, bad numbers and the warden are refused', () {
      final room = (Team.started()..wait(1)).room;
      final before = room.viewFor(Team.evacuee).correctionId;
      expectRefused(room, moveTo(assemblyX, courtyardAssemblyZ));
      expect(room.viewFor(Team.evacuee).correctionId, greaterThan(before));
      expectRefused(room, moveTo(double.nan, 0));
      expectRefused(room, moveTo(double.infinity, 0));
      expectRefused(room, moveTo(0, 11.8, floor: 1));
      expectRefused(room, moveTo(0, 11.8), token: Team.warden);
    });

    test('locked doors cannot be walked through', () {
      final hall = Team.started()..goTo(deviceOf(DeviceKind.cardReader));
      hall.wait(1);
      expectRefused(hall.room, moveTo(-7, 2));

      final end = Team.at(RoomId.yard)..goTo(deviceOf(DeviceKind.gateRelease));
      end.wait(2);
      expectRefused(end.room, moveTo(end.inside.evacueeX, 14.8));
    });

    test('the assembly point does not end the game before the doors open', () {
      final team = Team.at(RoomId.yard);
      team.choose(team.answer);
      expect(team.room.phase, GamePhase.playing);
      team.act(Team.warden, InputType.authorize, team.answer);
      expect(team.room.phase, GamePhase.playing);
      team.goToAssemblyPoint();
      expect(team.room.phase, GamePhase.escaped);
    });

    test('an honest player is never pulled back, whatever they bump into', () {
      final random = Random(7);
      var corrections = 0;
      var walked = 0.0;
      for (var game = 0; game < 25; game++) {
        final team = Team.at(RoomId.lab, seed: game);
        final started = team.inside;
        final open = {
          for (final name in started.openDoors) DoorId.values.byName(name),
        };
        var (x, z) = (started.evacueeX, started.evacueeZ);
        var angle = 0.0;
        for (var report = 0; report < 300; report++) {
          if (random.nextInt(8) == 0) angle = random.nextInt(16) * pi / 8;
          // The app moves every frame and reports ten times a second.
          for (var frame = 0; frame < 6; frame++) {
            const step = runSpeed / 60;
            final next = slideMove(
              x,
              z,
              sin(angle) * step,
              -cos(angle) * step,
              open,
            );
            walked += (next.x - x).abs() + (next.z - z).abs();
            (x, z) = (next.x, next.z);
          }
          team.room
            ..tick(0.1)
            ..handle(Team.evacuee, moveTo(x, z));
          if (team.room.phase != GamePhase.playing) break;
          if (team.inside.correctionId != started.correctionId) {
            corrections++;
            break;
          }
        }
      }
      expect(walked, greaterThan(300));
      expect(corrections, 0);
    });

    test('many small moves cannot beat the speed limit', () {
      final team = Team.started();
      for (var i = 0; i < 200; i++) {
        team.room.handle(
          Team.evacuee,
          moveTo(0, team.inside.evacueeZ - 0.25),
        );
      }
      expect(team.inside.evacueeZ, greaterThan(spawnZ - 3));
    });
  });

  group('smoke and air', () {
    test('the active room stays clear while the ones behind fill up', () {
      final team = Team.at(RoomId.lab)..wait(90);
      final smoke = team.desk.smokeByRoom;
      expect(smoke['library'], greaterThan(breathableSmoke));
      expect(smoke['lab'], isNull);
      expect(smoke['yard'], isNull);
    });

    test('air falls in smoke and comes back in clean air', () {
      final team = Team.at(RoomId.lab)
        ..goToRoom(RoomId.lab)
        ..wait(90);
      expect(team.inside.air, fullAir);
      team
        ..goToRoom(RoomId.library)
        ..wait(12);
      final low = team.inside.air;
      expect(low, lessThan(fullAir - 5));
      team
        ..goToRoom(RoomId.lab)
        ..wait(5);
      expect(team.inside.air, greaterThan(low));
    });
  });

  group('the blackout', () {
    test('has two incidents on each floor, and the stairs only once', () {
      final plans = <String>{};
      for (var seed = 0; seed < 60; seed++) {
        final plan = Team.started(seed: seed, level: Level.blackout).plan;
        plans.add('$plan');
        expect(plan.first, RoomId.foyer);
        expect(plan.last, RoomId.yard);
        expect(plan.toSet().length, 6);
        // Up once, and down once for the front doors.
        expect(
          [for (final room in plan) roomById(room).floor],
          [0, 0, 0, 1, 1, 0],
        );
      }
      // Three pairs of rooms on each floor, from either side.
      expect(plans.length, greaterThan(14));
    });

    test('turns off what has no power, until the warden switches it on', () {
      final team = Team.second(level: Level.blackout);
      final device = room(team);
      team.goTo(device);
      expect(team.act(Team.evacuee, InputType.choose, team.answer), isFalse);
      final zone = zoneOf(device.room)!;
      expect(team.act(Team.evacuee, InputType.power, zone.name), isFalse);
      expect(team.act(Team.warden, InputType.power, 'everything'), isFalse);
      expect(team.act(Team.warden, InputType.power, zone.name), isTrue);
      expect(team.act(Team.warden, InputType.power, zone.name), isFalse);
      // It takes a moment.
      expect(team.act(Team.evacuee, InputType.choose, team.answer), isFalse);
      expect(team.desk.powerIn, greaterThan(0));
      team.wait(powerDelay + 0.1);
      expect(team.desk.powerIn, isNull);
      expect(team.act(Team.evacuee, InputType.choose, team.answer), isTrue);
    });

    test('opens both staircases when the next incident is upstairs', () {
      final team = Team.second(level: Level.blackout);
      final stairs = {
        for (final door in doors)
          if (door.kind == DoorKind.stairs) door.id.name,
      };
      expect(team.desk.openDoors.toSet().intersection(stairs), isEmpty);
      team
        ..solve()
        ..solve();
      expect(team.desk.openDoors, containsAll(stairs));
    });

    test('asks the warden which stairs are safe, and tells the evacuee', () {
      final team = Team.second(level: Level.blackout)
        ..solve()
        ..solve();
      expect(team.inside.objective, contains('Ask your warden'));
      expect(team.desk.objective, contains('Choose the stairs'));
      bool choose(String token, String stairs) =>
          team.act(token, InputType.stairs, stairs);
      expect(choose(Team.evacuee, 'eastStairs'), isFalse);
      expect(choose(Team.warden, 'library'), isFalse);
      expect(choose(Team.warden, 'eastStairs'), isTrue);
      expect(team.inside.stairs, 'eastStairs');
      expect(team.inside.objective, contains('Take the East Stairs up'));
      // They may change their mind, and it holds for the way down as well.
      expect(choose(Team.warden, 'westStairs'), isTrue);
      team
        ..solve()
        ..solve();
      expect(team.inside.objective, contains('Take the West Stairs down'));
    });

    test('fills one staircase with smoke long before the other', () {
      for (var seed = 0; seed < 8; seed++) {
        final team = Team.second(seed: seed, level: Level.blackout)..wait(300);
        final smoky = team.room.smokeSourceForTesting;
        final safe = smoky == RoomId.westStairs
            ? RoomId.eastStairs
            : RoomId.westStairs;
        final smoke = team.desk.smokeByRoom;
        expect(smoke[smoky.name], greaterThan(0.8));
        expect(smoke[safe.name] ?? 0, lessThan(0.05));
      }
    });

    test('has no power switch or choice of stairs on the first level', () {
      final team = Team.at(RoomId.library);
      expect(team.act(Team.warden, InputType.stairs, 'eastStairs'), isFalse);
      expect(team.act(Team.warden, InputType.power, 'groundWest'), isFalse);
      expect(team.desk.poweredZone, isNull);
    });

    test('lets smoke through faster where the power holds the doors open', () {
      double hallSmoke({required bool power}) {
        final team = Team.second(seed: 3, level: Level.blackout);
        final west = team.room.smokeSourceForTesting == RoomId.westStairs;
        if (power) {
          team.act(
            Team.warden,
            InputType.power,
            (west ? PowerZone.groundWest : PowerZone.groundEast).name,
          );
        }
        team.wait(360);
        return team.desk.smokeByRoom['foyer'] ?? 0;
      }

      expect(hallSmoke(power: true), greaterThan(hallSmoke(power: false)));
    });

    test('can be won at a normal pace, with air to spare', () {
      final left = <double>[];
      for (var seed = 0; seed < 30; seed++) {
        final team = Team.started(seed: seed, level: Level.blackout);
        while (team.mission != team.plan.last) {
          final incident = team.mission != RoomId.foyer;
          if (incident) {
            final device = room(team);
            team
              ..goTo(device)
              ..light(device.room)
              // Comparing screens takes a while.
              ..wait(35);
          }
          if (team.room.phase != GamePhase.playing) break;
          team.solve();
        }
        if (team.room.phase == GamePhase.playing) {
          team
            ..solve()
            ..goToAssemblyPoint();
        }
        expect(team.room.phase, GamePhase.escaped, reason: 'seed $seed');
        left.add(team.inside.air);
      }
      left.sort();
      expect(left.first, greaterThan(40));
      // But the smoke is felt.
      expect(left.first, lessThan(100));
    });
  });

  group('the last level', () {
    Team finale({int seed = 1}) {
      final team = Team.started(seed: seed, level: Level.fightBack);
      while (team.mission != RoomId.gate) {
        team.solve();
      }
      return team;
    }

    /// Solves everything before the incident in [mission].
    Team before(RoomId mission, {int seed = 1}) {
      final team = Team.started(seed: seed, level: Level.fightBack);
      while (team.mission != mission) {
        team.solve();
      }
      return team;
    }

    test('only goes forward, without the stairs', () {
      final pairs = <String>{};
      for (var seed = 0; seed < 40; seed++) {
        final plan = Team.started(seed: seed, level: Level.fightBack).plan;
        expect(plan.first, RoomId.foyer);
        expect(plan.skip(3), [
          RoomId.yard,
          RoomId.gym,
          RoomId.field,
          RoomId.gate,
        ]);
        expect(plan.toSet().length, 7);
        pairs.add('${plan.skip(1).take(2)}');
      }
      expect(pairs.length, 3);
    });

    test('has light everywhere, and nothing to switch', () {
      final team = before(RoomId.gym);
      expect(team.act(Team.warden, InputType.power, 'groundWest'), isFalse);
      expect(team.act(Team.warden, InputType.stairs, 'eastStairs'), isFalse);
    });

    test('locks the gate again in front of the evacuee', () {
      for (var seed = 0; seed < 10; seed++) {
        final team = before(RoomId.field, seed: seed);
        final gate = DoorId.fieldGate.name;
        expect(team.desk.openDoors, contains(gate));
        team.goTo(deviceOf(DeviceKind.gatePanel));
        expect(team.desk.openDoors, isNot(contains(gate)));
        expect(team.desk.notice!.good, isFalse);
        // On the right side of it, where the panel is.
        expect(team.inside.evacueeZ, lessThan(30));
        expect(team.inside.evacuee!.gateCode, team.answer);
      }
    });

    test('opens the gate only with the code that the evacuee reads', () {
      final team = before(RoomId.field)..goTo(deviceOf(DeviceKind.gatePanel));
      final code = team.answer;
      expect(code, matches(r'^\d{4}$'));
      // Not before the evacuee has read it, and the warden never sees it.
      expect(team.act(Team.warden, InputType.authorize, code), isFalse);
      expect(team.act(Team.evacuee, InputType.choose, code), isTrue);
      expect('${team.desk.toJson()}', isNot(contains(code)));
      expect(team.desk.warden!.targets, isEmpty);
      for (final wrong in [
        '12',
        'open',
        '',
        code == '1234' ? '4321' : '1234',
      ]) {
        team.act(Team.warden, InputType.authorize, wrong);
        expect(team.desk.step, MissionStep.authorize, reason: wrong);
      }
      expect(team.desk.wrongChoices, 0);
      team.wait(2);
      expect(team.act(Team.warden, InputType.authorize, code), isTrue);
      expect(team.desk.openDoors, contains(DoorId.fieldGate.name));
    });

    test('sends the warden one fake message, which names the wrong target', () {
      final when = <RoomId>{};
      var rightByChance = 0;
      for (var seed = 0; seed < 60; seed++) {
        final team = Team.started(seed: seed, level: Level.fightBack);
        final seen = <RoomId>[];
        while (team.mission != team.plan.last) {
          if (team.mission == RoomId.foyer) {
            team.solve();
            continue;
          }
          // At the doors and the gate there is nothing to get wrong.
          final chosen = team.targets.length > 1
              ? team.wrongTarget
              : team.answer;
          team
            ..choose(chosen)
            ..wait(3);
          final message = team.desk.warden!.fakeMessage;
          if (message != null) {
            seen.add(team.mission);
            expect(message, isNot(chosen));
            expect(team.targets, contains(message));
            if (message == team.answer) rightByChance++;
          }
          expect('${team.inside.toJson()}', isNot(contains('fakeMessage')));
          team.solve();
        }
        expect(seen, hasLength(1), reason: 'seed $seed');
        when.addAll(seen);
      }
      // It comes at different times, and is as often right as any other name.
      expect(when.length, greaterThanOrEqualTo(3));
      expect(rightByChance, inInclusiveRange(8, 40));
    });

    test('forgives a team that falls for the message, but tells them', () {
      for (var seed = 0; seed < 40; seed++) {
        final team = Team.started(seed: seed, level: Level.fightBack)..solve();
        final smoke = team.desk.smokeByRoom;
        team
          ..choose(team.answer)
          ..wait(3);
        final message = team.desk.warden!.fakeMessage;
        if (message == null) continue;
        expect(team.act(Team.warden, InputType.authorize, message), isTrue);
        expect(team.desk.notice!.title, 'That message was a fake');
        expect(team.desk.wrongChoices, 0);
        expect(team.desk.smokeByRoom.keys, smoke.keys);
        expect(team.desk.step, MissionStep.investigate);
        expect(team.desk.warden!.fakeMessage, isNull);
        team.solve();
        return;
      }
      fail('The message never came first');
    });

    test('takes time for a wrong choice where there is no smoke', () {
      for (final mission in [RoomId.gym, RoomId.gate]) {
        final team = before(mission);
        final wrong = team.wrongTarget;
        team.choose(wrong);
        final left = team.desk.secondsLeft;
        team.act(Team.warden, InputType.authorize, wrong);
        expect(team.desk.wrongChoices, 1);
        expect(team.desk.secondsLeft, closeTo(left - outdoorPenalty, 0.01));
      }
    });

    test('leaves each player alone with several suspects, both with one', () {
      final alone = <int, int>{};
      final thieves = <int>{};
      for (var seed = 0; seed < 60; seed++) {
        final team = finale(seed: seed)
          ..goTo(deviceOf(DeviceKind.gateTerminal));
        final inside = team.inside.evacuee!;
        final desk = team.desk.warden!;
        expect(inside.suspects, desk.suspects);
        expect(inside.suspects, hasLength(4));
        expect(desk.targets, desk.suspects);
        final forInside = inside.suspects!.toSet()..removeAll(inside.cleared!);
        final forDesk = desk.suspects!.toSet()..removeAll(desk.cleared!);
        expect(forInside.length, inInclusiveRange(2, 3));
        expect(forDesk.length, inInclusiveRange(2, 3));
        expect(forInside.intersection(forDesk), {team.answer});
        alone.update(forInside.length, (n) => n + 1, ifAbsent: () => 1);
        thieves.add(inside.suspects!.indexOf(team.answer));
      }
      // Sometimes the evacuee knows more, sometimes the warden.
      expect(alone.keys, containsAll([2, 3]));
      expect(thieves, {0, 1, 2, 3});
    });

    test('never tells a player whom only the other one cleared', () {
      for (var seed = 0; seed < 20; seed++) {
        final team = Team.started(seed: seed, level: Level.fightBack);
        final told = {Team.evacuee: <String>{}, Team.warden: <String>{}};
        final name = RegExp(r'Your logs clear ([A-Z]\. \w+):');
        void listen() {
          for (final (token, view) in [
            (Team.evacuee, team.inside),
            (Team.warden, team.desk),
          ]) {
            final match = name.firstMatch(view.notice?.text ?? '');
            if (match != null) told[token]!.add(match.group(1)!);
          }
        }

        while (team.mission != RoomId.gate) {
          if (team.inside.step == MissionStep.takeCard) {
            team.solve();
            continue;
          }
          team.choose(team.answer);
          team.act(Team.warden, InputType.authorize, team.answer);
          listen();
          team.wait(securedSeconds + 0.1);
        }
        expect(told[Team.evacuee]!.intersection(told[Team.warden]!), isEmpty);
        expect(told.values.expand((names) => names).length, 3);
        expect(team.inside.evacuee!.cleared!.toSet(), told[Team.evacuee]);
        expect(team.desk.warden!.cleared!.toSet(), told[Team.warden]);
      }
    });

    test('can be won at a normal pace', () {
      for (var seed = 0; seed < 20; seed++) {
        final team = Team.started(seed: seed, level: Level.fightBack);
        while (team.mission != team.plan.last) {
          if (team.mission != RoomId.foyer && team.mission != RoomId.yard) {
            team
              ..goTo(room(team))
              ..wait(40);
          }
          team.solve();
        }
        team
          ..solve()
          ..goToAssemblyPoint();
        expect(team.room.phase, GamePhase.escaped, reason: 'seed $seed');
        expect(team.inside.air, greaterThan(30));
      }
    });
  });

  group('a dropped connection', () {
    test('stops everything, then carries on after a quick rejoin', () {
      final team = Team.at(RoomId.library)..wait(5);
      team.goTo(deviceOf(DeviceKind.mailTerminal));
      final left = team.inside.secondsLeft;
      team.room.disconnect(Team.warden);
      team.wait(4);
      expect(team.room.phase, GamePhase.paused);
      expect(team.inside.rejoinSecondsLeft, closeTo(6, 0.01));
      expect(team.inside.secondsLeft, left);
      expect(team.act(Team.evacuee, InputType.choose, team.answer), isFalse);
      team.room.connect(Team.warden);
      expect(team.room.phase, GamePhase.playing);
      expect(team.desk.rejoinSecondsLeft, isNull);
      expect(team.act(Team.evacuee, InputType.choose, team.answer), isTrue);
    });

    test('keeps the evacuee\'s choice waiting for the warden', () {
      final team = Team.at(RoomId.library);
      team.choose(team.answer);
      team.room
        ..disconnect(Team.warden)
        ..connect(Team.warden);
      expect(team.desk.step, MissionStep.authorize);
      expect(team.act(Team.warden, InputType.authorize, team.answer), isTrue);
    });

    test('ends the game after $rejoinSeconds seconds, with a result', () {
      final team = Team.at(RoomId.lab);
      team.room.disconnect(Team.warden);
      team.wait(rejoinSeconds + 0.1);
      expect(team.room.phase, GamePhase.failed);
      expect(team.inside.result!.headline, 'Connection lost');
      expect(team.inside.result!.roomsSecured, 1);
    });
  });

  group('the lobby', () {
    test('needs two connected players to start', () {
      final room = GameRoom('TEST', Random(1))
        ..addSeat(Team.evacuee)
        ..connect(Team.evacuee);
      final start = PlayerInput(type: InputType.start, action: 1);
      expect(room.handle(Team.evacuee, start), isFalse);
      expect(room.phase, GamePhase.lobby);
    });

    test('refuses a third player and strangers', () {
      final room = Team.started().room;
      expect(() => room.addSeat('third'), throwsA(isA<GameException>()));
      expect(() => room.viewFor('third'), throwsA(isA<GameException>()));
      expect(
        () => room.handle('third', PlayerInput(type: InputType.start)),
        throwsA(isA<GameException>()),
      );
    });

    test('frees the seat of a player who left, but not during a game', () {
      final team = Team.started();
      team.room.disconnect(Team.evacuee);
      expect(() => team.room.addSeat('new'), throwsA(isA<GameException>()));
      team.wait(rejoinSeconds + 0.1);
      expect(team.room.phase, GamePhase.failed);

      expect(team.room.addSeat('new'), Team.evacuee);
      expect(team.room.viewFor('new').role, PlayerRole.evacuee);
      expect(() => team.inside, throwsA(isA<GameException>()));
      expect(() => team.room.addSeat('third'), throwsA(isA<GameException>()));
    });

    test('gives out opposite roles and can swap them', () {
      final room = GameRoom('TEST', Random(1))
        ..addSeat('a', preferred: PlayerRole.warden)
        ..addSeat('b', preferred: PlayerRole.warden);
      expect(room.viewFor('a').role, PlayerRole.warden);
      expect(room.viewFor('b').role, PlayerRole.evacuee);
      room.handle('b', PlayerInput(type: InputType.swapRoles, action: 1));
      expect(room.viewFor('a').role, PlayerRole.evacuee);
    });

    test('sets the level, which is fixed once the game starts', () {
      final team = Team();
      for (final level in Level.values.reversed) {
        final picked = team.act(Team.evacuee, InputType.setLevel, level.name);
        expect(picked, level.isReady);
        if (!picked) continue;
        expect(team.desk.levelName, level.name);
        expect(team.desk.secondsLeft, level.seconds);
      }
      expect(
        team.act(Team.evacuee, InputType.setLevel, 'impossible'),
        isFalse,
      );
      team.act(Team.evacuee, InputType.start);
      expect(
        team.act(Team.evacuee, InputType.setLevel, 'lockdown'),
        isFalse,
      );
      expect(team.act(Team.evacuee, InputType.swapRoles), isFalse);
      expect(team.act(Team.evacuee, InputType.playAgain), isFalse);
      expect(team.inside.levelName, 'lockdown');
    });
  });

  group('messages between the players', () {
    test('reach the other seat, in the lobby and in a game', () {
      final team = Team();
      expect(
        team.act(Team.warden, InputType.say, '  Can you\nhear me? '),
        true,
      );
      team.act(Team.evacuee, InputType.start);
      expect(team.act(Team.evacuee, InputType.say, 'Loud and clear'), isTrue);
      expect(
        [for (final m in team.inside.messages) (m.mine, m.text)],
        [(false, 'Can you hear me?'), (true, 'Loud and clear')],
      );
      expect(
        [for (final m in team.desk.messages) (m.mine, m.text)],
        [(true, 'Can you hear me?'), (false, 'Loud and clear')],
      );
    });

    test('are short, never empty, and only the last few are kept', () {
      final team = Team.started();
      expect(team.act(Team.evacuee, InputType.say), isFalse);
      expect(team.act(Team.evacuee, InputType.say, ' \n '), isFalse);
      expect(team.act(Team.evacuee, InputType.say, 'a' * 9000), isTrue);
      expect(team.desk.messages.single.text, hasLength(maxMessageLength));
      for (var i = 0; i < keptMessages; i++) {
        team.wait(1);
        expect(team.act(Team.evacuee, InputType.say, 'Message $i'), isTrue);
      }
      expect(team.desk.messages, hasLength(keptMessages));
      expect(team.desk.messages.first.text, 'Message 0');
    });

    test('cannot flood the other player', () {
      final team = Team.started();
      final sent = [
        for (var i = 0; i < 30; i++)
          team.act(Team.evacuee, InputType.say, 'Hi'),
      ];
      expect(sent.where((went) => went).length, lessThan(10));
    });

    test('are not shown to whoever takes over a seat', () {
      final team = Team();
      team.act(Team.warden, InputType.say, 'My number is 555');
      team.room.disconnect(Team.evacuee);
      team.room.addSeat('new');
      expect(team.room.viewFor('new').messages, isEmpty);
    });
  });
}
