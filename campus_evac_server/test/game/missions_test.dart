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

String domainOf(EmailClue email) => email.senderAddress.split('@').last;

/// Seconds between the two times each badge was seen, and where.
Map<String, ({int gap, String from, String to})> trips(WardenPanel warden) {
  final seen = <String, List<BadgeSighting>>{};
  for (final event in warden.sightings!) {
    seen.putIfAbsent(event.badge, () => []).add(event);
  }
  return seen.map(
    (badge, events) => MapEntry(badge, (
      gap: events[1].second - events[0].second,
      from: events[0].place,
      to: events[1].place,
    )),
  );
}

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

      test('find exactly one fake message', () {
        solves(
          RoomId.library,
          (evacuee, warden) => [
            for (final email in evacuee.emails!)
              if (!warden.trustedDomains!.contains(domainOf(email))) email.id,
          ],
        );
      });

      test('find exactly one compromised computer', () {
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

      test('find exactly one copied badge', () {
        solves(RoomId.cafeteria, (evacuee, warden) {
          final impossible = <String>[];
          trips(warden).forEach((badge, trip) {
            // Two scans at one door need no walk at all.
            if (trip.from == trip.to) return;
            final route = evacuee.routes!.singleWhere(
              (r) => {r.from, r.to}.containsAll([trip.from, trip.to]),
            );
            // Never a close call, so nobody has to argue about a second.
            expect((trip.gap - route.seconds).abs(), greaterThanOrEqualTo(5));
            if (trip.gap < route.seconds) impossible.add(badge);
          });
          return impossible;
        });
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

      test('find the one genuine announcement', () {
        for (var seed = 0; seed < games; seed++) {
          final mission = AnnouncementMission(Random(seed), decoys: decoys);
          final (evacuee, warden) = evidence(mission);
          bool matches(AnnouncementClue item, {bool? onDuty}) =>
              warden.contacts!.any(
                (row) =>
                    row.person == item.person &&
                    row.phone == item.phone &&
                    (onDuty == null || row.isOnDuty == onDuty),
              );
          final all = evacuee.announcements!;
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

    test('from the announcements, or from the staff list', () {
      for (final pick in [0, 3]) {
        expectGuess(
          RoomId.broadcast,
          (evacuee, _) => evacuee.announcements![pick].id,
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
        'shortest domain': (e) => e
            .reduce((a, b) => domainOf(a).length <= domainOf(b).length ? a : b)
            .id,
        'longest domain': (e) => e
            .reduce((a, b) => domainOf(a).length >= domainOf(b).length ? a : b)
            .id,
        'first in the alphabet': (e) => e
            .reduce((a, b) => domainOf(a).compareTo(domainOf(b)) < 0 ? a : b)
            .id,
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

    test('no sender looks different from the others', () {
      for (var seed = 0; seed < games; seed++) {
        final (evacuee, _) = evidence(PhishingMission(Random(seed)));
        final domains = evacuee.emails!.map(domainOf).toList();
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

    test('at the badge terminal', () {
      for (final (name, pick) in <(String, String Function(List<BadgeClue>))>[
        ('first', (b) => b.first.id),
        ('last', (b) => b.last.id),
      ]) {
        final rate = successOf(
          RoomId.cafeteria,
          (evacuee, _) => pick(evacuee.badges!),
        );
        expect(rate, closeTo(1 / 3, 0.07), reason: name);
      }
    });
  });

  group('the warden alone cannot do better than a guess', () {
    test('from the trusted domains, which name no message', () {
      for (var seed = 0; seed < games; seed++) {
        final (evacuee, warden) = evidence(PhishingMission(Random(seed)));
        final used = evacuee.emails!.map(domainOf).toSet();
        // One more trusted domain than was used, so counting tells nothing.
        expect(warden.trustedDomains!.toSet().difference(used).length, 1);
        expect(warden.trustedDomains!.length, evacuee.emails!.length);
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

    test('from the gaps, whether short, middling or long', () {
      for (var rank = 0; rank < 3; rank++) {
        final rate = successOf(RoomId.cafeteria, (_, warden) {
          final byGap = trips(warden).entries.toList()
            ..sort((a, b) => a.value.gap.compareTo(b.value.gap));
          return byGap[rank].key;
        });
        expect(rate, closeTo(1 / 3, 0.07), reason: 'rank $rank');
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

  test('two uses of one badge fall in the same minute', () {
    for (var seed = 0; seed < games; seed++) {
      final (_, warden) = evidence(BadgeMission(Random(seed), decoys: 2));
      final minutes = <String, Set<int>>{};
      for (final event in warden.sightings!) {
        minutes.putIfAbsent(event.badge, () => {}).add(event.second ~/ 60);
        expect(event.time, matches(r'^\d\d:\d\d:\d\d$'));
      }
      expect(minutes.values.every((m) => m.length == 1), isTrue);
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
