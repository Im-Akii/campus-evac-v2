import 'dart:math';

import 'package:campus_evac_server/src/game/missions.dart';
import 'package:campus_evac_server/src/generated/protocol.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:test/test.dart';

const games = 600;
const incidents = [
  RoomId.library,
  RoomId.lab,
  RoomId.cafeteria,
  RoomId.serverRoom,
  RoomId.staffRoom,
  RoomId.broadcast,
];

/// Everything each player could ever see of a mission.
(EvacueePanel, WardenPanel) evidence(Mission mission) {
  final evacuee = EvacueePanel();
  final warden = WardenPanel(targets: mission.targets);
  mission
    ..addEvacueeClues(evacuee, (_) => true)
    ..addWardenClues(warden);
  return (evacuee, warden);
}

/// How often one player alone would be right by always using [guess].
double successOf(
  RoomId room,
  String Function(EvacueePanel evacuee, WardenPanel warden) guess, {
  int decoys = 0,
}) {
  var right = 0;
  for (var seed = 0; seed < games; seed++) {
    final mission = Mission.of(room, Random(seed), decoys: decoys);
    final (evacuee, warden) = evidence(mission);
    if (guess(evacuee, warden) == mission.answer) right++;
  }
  return right / games;
}

/// Where the board says that somebody is.
String placeOf(EvacueePanel evacuee, String person) =>
    evacuee.people!.singleWhere((row) => row.person == person).place;

void main() {
  for (final level in Level.values) {
    final decoys = level.extraDecoys;

    group('${level.label}: both players together', () {
      void solves(
        RoomId room,
        List<String> Function(EvacueePanel, WardenPanel) solve,
      ) {
        for (var seed = 0; seed < games; seed++) {
          final mission = Mission.of(room, Random(seed), decoys: decoys);
          final (evacuee, warden) = evidence(mission);
          expect(solve(evacuee, warden), [
            mission.answer,
          ], reason: 'seed $seed');
          expect(mission.targets, contains(mission.answer));
          expect(mission.targets.toSet().length, mission.targets.length);
          expect(mission.targets.length, greaterThanOrEqualTo(3));
        }
      }

      test('find exactly one email that is a trap', () {
        solves(
          RoomId.library,
          (evacuee, warden) => [
            for (final email in evacuee.emails!)
              if (!warden.realSites!.contains(email.link)) email.id,
          ],
        );
      });

      test('find exactly one computer that steals files', () {
        solves(
          RoomId.lab,
          (evacuee, warden) => [
            for (final pc in evacuee.computers!)
              if (warden.traffic!.any(
                    (r) => r.id == pc.id && r.megabytes > 40,
                  ) &&
                  !pc.activity.contains('done'))
                pc.id,
          ],
        );
      });

      test('find exactly one stolen password', () {
        solves(
          RoomId.cafeteria,
          (evacuee, warden) => [
            for (final row in warden.signIns!)
              if (placeOf(evacuee, row.person) != row.place) row.person,
          ],
        );
      });
    });
  }

  /// The newest good backup from before the attack.
  String? cleanDrive(EvacueePanel evacuee, String attackBegan) {
    final usable = [
      for (final drive in evacuee.drives!)
        if (drive.isComplete && drive.made.compareTo(attackBegan) < 0) drive,
    ]..sort((a, b) => a.made.compareTo(b.made));
    return usable.lastOrNull?.id;
  }

  for (final decoys in [1, 2]) {
    group('with $decoys more decoys, both players together', () {
      test('find the one clean backup', () {
        for (var seed = 0; seed < games; seed++) {
          final mission = BackupMission(Random(seed), decoys: decoys);
          final (evacuee, warden) = evidence(mission);
          expect(cleanDrive(evacuee, warden.attackBegan!), mission.answer);
          expect(evacuee.drives!.map((d) => d.made).toSet().length, 3 + decoys);
          expect(mission.targets.length, lessThanOrEqualTo(5));
        }
      });

      test('find the one account with something extra', () {
        for (var seed = 0; seed < games; seed++) {
          final mission = PrivilegeMission(Random(seed), decoys: decoys);
          final (evacuee, warden) = evidence(mission);
          final extra = [
            for (final account in warden.accounts!)
              if (account.allowed
                  .toSet()
                  .difference(
                    evacuee.duties!
                        .singleWhere((row) => row.person == account.person)
                        .needs
                        .toSet(),
                  )
                  .isNotEmpty)
                account.person,
          ];
          expect(extra, [mission.answer]);
        }
      });

      test('find the one real caller', () {
        for (var seed = 0; seed < games; seed++) {
          final mission = CallerMission(Random(seed), decoys: decoys);
          final (evacuee, warden) = evidence(mission);
          bool matches(CallClue item, {bool? onDuty}) => warden.contacts!.any(
            (row) =>
                row.person == item.person &&
                row.phone == item.phone &&
                (onDuty == null || row.isOnDuty == onDuty),
          );
          final all = evacuee.calls!;
          expect(
            [
              for (final item in all)
                if (matches(item, onDuty: true)) item.id,
            ],
            [mission.answer],
          );
          // A right number alone is not enough.
          expect(all.where(matches).length, 2);
        }
      });
    });
  }

  group('the networks in the gym', () {
    String placeOf(WardenPanel warden, String code) =>
        warden.accessPoints!.singleWhere((point) => point.code == code).place;

    test('hold exactly one that belongs somewhere else', () {
      for (var seed = 0; seed < games; seed++) {
        final mission = WifiMission(Random(seed));
        final (evacuee, warden) = evidence(mission);
        expect(evacuee.networks!.map((n) => n.name).toSet(), hasLength(1));
        expect(
          [
            for (final network in evacuee.networks!)
              if (placeOf(warden, network.code) != 'Gym') network.id,
          ],
          [mission.answer],
        );
        // More codes than the scanner hears, in the gym and elsewhere.
        expect(warden.accessPoints, hasLength(8));
        expect(warden.accessPoints!.where((p) => p.place == 'Gym').length, 4);
      }
    });

    test('leave each player alone with a guess', () {
      for (final pick in [0, 3]) {
        expect(
          successOf(RoomId.gym, (evacuee, _) => evacuee.networks![pick].id),
          closeTo(1 / 4, 0.06),
        );
        expect(
          successOf(RoomId.gym, (_, warden) => warden.targets[pick]),
          closeTo(1 / 4, 0.06),
        );
      }
      expect(
        successOf(RoomId.gym, (evacuee, _) {
          final byCode = [...evacuee.networks!]
            ..sort((a, b) => a.code.compareTo(b.code));
          return byCode.first.id;
        }),
        closeTo(1 / 4, 0.06),
      );
    });
  });

  group('one player alone is left guessing upstairs', () {
    void expectGuess(
      RoomId room,
      String Function(EvacueePanel evacuee, WardenPanel warden) guess, {
      required int among,
    }) => expect(
      successOf(room, guess, decoys: 1),
      closeTo(1 / among, 0.07),
      reason: room.name,
    );

    test('from the drives, whether the newest, the oldest or in between', () {
      for (var rank = 0; rank < 3; rank++) {
        expectGuess(RoomId.serverRoom, (evacuee, _) {
          final good = evacuee.drives!.where((d) => d.isComplete).toList()
            ..sort((a, b) => a.made.compareTo(b.made));
          return good[rank].id;
        }, among: 3);
      }
    });

    test('from the time of the attack, which names no drive', () {
      expectGuess(
        RoomId.serverRoom,
        (_, warden) => warden.targets.first,
        among: 4,
      );
    });

    test('from the duty board or the accounts, by how long the lists are', () {
      expectGuess(
        RoomId.staffRoom,
        (evacuee, _) => evacuee.duties!
            .reduce((a, b) => a.needs.length >= b.needs.length ? a : b)
            .person,
        among: 4,
      );
      expectGuess(
        RoomId.staffRoom,
        (evacuee, _) => evacuee.duties!.last.person,
        among: 4,
      );
      // The one with too little can be ruled out, but no more than that.
      expect(
        successOf(
          RoomId.staffRoom,
          (_, warden) => warden.accounts!
              .reduce((a, b) => a.allowed.length >= b.allowed.length ? a : b)
              .person,
          decoys: 1,
        ),
        lessThan(0.42),
      );
    });

    test('from the calls, or from the staff list', () {
      for (final pick in [0, 3]) {
        expectGuess(
          RoomId.broadcast,
          (evacuee, _) => evacuee.calls![pick].id,
          among: 4,
        );
      }
      expectGuess(
        RoomId.broadcast,
        (_, warden) => warden.targets.last,
        among: 4,
      );
    });
  });

  group('the evacuee alone cannot do better than a guess', () {
    test('at the mail terminal', () {
      final tricks = <String, String Function(List<EmailClue>)>{
        'first': (e) => e.first.id,
        'last': (e) => e.last.id,
        'shortest website': (e) =>
            e.reduce((a, b) => a.link.length <= b.link.length ? a : b).id,
        'longest website': (e) =>
            e.reduce((a, b) => a.link.length >= b.link.length ? a : b).id,
        'first in the alphabet': (e) =>
            e.reduce((a, b) => a.link.compareTo(b.link) < 0 ? a : b).id,
        'the help desk': (e) => e
            .firstWhere(
              (m) => m.senderName == 'IT Help Desk',
              orElse: () => e.first,
            )
            .id,
      };
      tricks.forEach((name, pick) {
        final rate = successOf(
          RoomId.library,
          (evacuee, _) => pick(evacuee.emails!),
        );
        expect(rate, closeTo(1 / 3, 0.07), reason: name);
      });
    });

    test('no website looks different from the others', () {
      for (var seed = 0; seed < games; seed++) {
        final (evacuee, _) = evidence(PhishingMission(Random(seed)));
        final domains = [for (final email in evacuee.emails!) email.link];
        expect(domains.toSet().length, domains.length);
        expect(domains.map((d) => d.split('-').first).toSet().length, 1);
        expect(domains.every((d) => d.endsWith('.test')), isTrue);
      }
    });

    test('in the lab, where two screens say exactly the same', () {
      for (var seed = 0; seed < games; seed++) {
        final mission = NetworkMission(Random(seed));
        final (evacuee, _) = evidence(mission);
        final screen = evacuee.computers!
            .firstWhere((pc) => pc.id == mission.answer)
            .activity;
        expect(
          evacuee.computers!.where((pc) => pc.activity == screen).length,
          2,
        );
      }
      final rate = successOf(
        RoomId.lab,
        (evacuee, _) => evacuee.computers!
            .firstWhere(
              (pc) =>
                  pc.activity.contains('Nothing is running') ||
                  pc.activity.contains('No programs'),
            )
            .id,
      );
      expect(rate, closeTo(1 / 2, 0.08));
    });

    test('from who is where, and which accounts there are', () {
      for (final decoys in [0, 1, 2]) {
        final accounts = 3 + decoys;
        for (final (name, pick) in <(String, String Function(EvacueePanel))>[
          ('first', (panel) => panel.logins!.first),
          ('last', (panel) => panel.logins!.last),
          (
            'first on the board',
            (panel) => panel.people!
                .firstWhere((row) => panel.logins!.contains(row.person))
                .person,
          ),
        ]) {
          final rate = successOf(
            RoomId.cafeteria,
            (evacuee, _) => pick(evacuee),
            decoys: decoys,
          );
          expect(rate, closeTo(1 / accounts, 0.07), reason: '$name, $decoys');
        }
      }
    });

    test('everybody on the board is in a room of their own', () {
      for (var seed = 0; seed < games; seed++) {
        final (evacuee, warden) = evidence(
          PasswordMission(Random(seed), decoys: 2),
        );
        final places = {for (final row in evacuee.people!) row.place};
        expect(places.length, evacuee.people!.length);
        // One more person than accounts, and that is where the hacker sits.
        expect(evacuee.people!.length, evacuee.logins!.length + 1);
        final used = {for (final row in warden.signIns!) row.place};
        expect(used.length, warden.signIns!.length);
        expect(places.containsAll(used), isTrue);
        // Rooms of the map would look empty when the evacuee walks through.
        for (final room in RoomId.values) {
          expect(places, isNot(contains(room.label)));
        }
      }
    });
  });

  group('the warden alone cannot do better than a guess', () {
    test('from the real websites, which name no email', () {
      for (var seed = 0; seed < games; seed++) {
        final (evacuee, warden) = evidence(PhishingMission(Random(seed)));
        final used = {for (final email in evacuee.emails!) email.link};
        // One more website than was used, so counting tells nothing.
        expect(warden.realSites!.toSet().difference(used).length, 1);
        expect(warden.realSites!.length, evacuee.emails!.length);
      }
      expect(
        successOf(RoomId.library, (_, warden) => warden.targets.first),
        closeTo(1 / 3, 0.07),
      );
    });

    test('from the traffic, where another computer is just as busy', () {
      for (final decoys in [0, 1, 2]) {
        final busyCount = decoys == 0 ? 2 : 3;
        for (var seed = 0; seed < games; seed++) {
          final (_, warden) = evidence(
            NetworkMission(Random(seed), decoys: decoys),
          );
          expect(
            warden.traffic!.where((row) => row.megabytes > 40).length,
            busyCount,
          );
          // All of the busy ones send to somewhere outside.
          final outside = {
            for (final row in warden.traffic!)
              if (row.sendsTo != 'the school server') row.sendsTo,
          };
          expect(outside.length, busyCount);
          for (final address in outside) {
            expect(
              address,
              matches(r'^(192\.0\.2|198\.51\.100|203\.0\.113)\.\d+$'),
            );
          }
        }
        final rate = successOf(
          RoomId.lab,
          (_, warden) => warden.traffic!
              .reduce((a, b) => a.megabytes >= b.megabytes ? a : b)
              .id,
          decoys: decoys,
        );
        expect(rate, closeTo(1 / busyCount, 0.08));
      }
    });

    test('from the sign-ins, which are all in different rooms', () {
      for (var pick = 0; pick < 3; pick++) {
        final rate = successOf(
          RoomId.cafeteria,
          (_, warden) => warden.signIns![pick].person,
        );
        expect(rate, closeTo(1 / 3, 0.07), reason: 'row $pick');
      }
    });
  });

  test('a new game brings new evidence and a new answer', () {
    for (final room in [RoomId.foyer, ...incidents]) {
      final answers = <String>{};
      final looks = <String>{};
      for (var seed = 0; seed < 50; seed++) {
        final mission = Mission.of(room, Random(seed));
        final (evacuee, warden) = evidence(mission);
        answers.add(mission.answer);
        looks.add('${evacuee.toJson()} ${warden.toJson()}');
      }
      expect(answers.length, greaterThanOrEqualTo(3), reason: room.name);
      expect(looks.length, 50, reason: room.name);
    }
  });

  test('every incident is a step of the attack, with a lesson', () {
    for (final room in [...incidents, RoomId.gym]) {
      final mission = Mission.of(room, Random(3), decoys: 1);
      expect(alertIn(room), isNotNull);
      expect(Mission.incidentIn(room), isNotNull);
      expect(mission.success.text, contains('In real life, '));
      // The players read the alert before they solve anything.
      for (final target in mission.targets) {
        expect(alertIn(room), isNot(contains(target)));
      }
    }
  });

  test('every device the missions send the evacuee to belongs to them', () {
    for (final room in [RoomId.foyer, ...incidents, RoomId.yard]) {
      final mission = Mission.of(room, Random(1), decoys: 2);
      for (final target in mission.targets) {
        expect(mission.deviceFor(target).incident, room);
      }
    }
  });
}
