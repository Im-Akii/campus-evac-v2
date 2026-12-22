import 'dart:math';

import 'package:campus_evac_server/src/game/puzzles.dart';
import 'package:campus_evac_server/src/generated/protocol.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:test/test.dart';

const games = 400;

(EvacueePanel, WardenPanel) cluesOf(Puzzle puzzle) {
  final evacuee = EvacueePanel(smokeHere: 0, atTerminal: true);
  final warden = WardenPanel(smokeByRoom: {});
  puzzle
    ..addEvacueeClues(evacuee)
    ..addWardenClues(warden);
  return (evacuee, warden);
}

int minutes(String time) {
  final parts = time.split(':');
  return int.parse(parts[0]) * 60 + int.parse(parts[1]);
}

/// Minutes between the two uses of each badge, and the two places.
Map<String, (int, Set<String>)> badgeTrips(WardenPanel warden) {
  final byBadge = <String, List<EntryRow>>{};
  for (final row in warden.entries!) {
    byBadge.putIfAbsent(row.badge, () => []).add(row);
  }
  return byBadge.map(
    (badge, rows) => MapEntry(badge, (
      minutes(rows[1].time) - minutes(rows[0].time),
      {rows[0].place, rows[1].place},
    )),
  );
}

void main() {
  test('every puzzle offers its answer among the options', () {
    for (final room in puzzleOrder) {
      for (var seed = 0; seed < games; seed++) {
        final puzzle = Puzzle.create(room, Random(seed));
        expect(puzzle.optionIds, contains(puzzle.answerId));
        expect(puzzle.optionIds.length, greaterThanOrEqualTo(3));
      }
    }
  });

  test('answers move around between games', () {
    for (final room in [RoomId.library, RoomId.lab]) {
      final counts = <String, int>{};
      for (var seed = 0; seed < games; seed++) {
        final puzzle = Puzzle.create(room, Random(seed));
        counts.update(puzzle.answerId, (n) => n + 1, ifAbsent: () => 1);
      }
      final options = Puzzle.create(room, Random(0)).optionIds.length;
      expect(counts.length, options);
      // No option may be a much better guess than the others.
      expect(counts.values.reduce(max), lessThan(games / options * 1.5));
    }
  });

  group('library', () {
    test('both screens together leave exactly one fake sender', () {
      for (var seed = 0; seed < games; seed++) {
        final puzzle = PhishingPuzzle(Random(seed));
        final (evacuee, warden) = cluesOf(puzzle);
        final fakes = evacuee.emails!.where(
          (email) => !warden.staffDomains!.contains(
            email.senderAddress.split('@').last,
          ),
        );
        expect(fakes.single.id, puzzle.answerId);
      }
    });

    test('no sender uses a subdomain, which would really be genuine', () {
      for (var seed = 0; seed < games; seed++) {
        final (evacuee, warden) = cluesOf(PhishingPuzzle(Random(seed)));
        final domains = [
          ...warden.staffDomains!,
          for (final email in evacuee.emails!)
            email.senderAddress.split('@').last,
        ];
        expect(domains.every((d) => d.split('.').length == 2), isTrue);
      }
    });

    test('every fake domain is a real one in some other game', () {
      final real = <String>{};
      final fake = <String>{};
      for (var seed = 0; seed < games; seed++) {
        final puzzle = PhishingPuzzle(Random(seed));
        final (evacuee, warden) = cluesOf(puzzle);
        real.addAll(warden.staffDomains!);
        fake.add(
          evacuee.emails!
              .firstWhere((email) => email.id == puzzle.answerId)
              .senderAddress
              .split('@')
              .last,
        );
      }
      expect(real, containsAll(fake));
    });
  });

  group('computer lab', () {
    test('both screens together leave exactly one infected PC', () {
      for (var seed = 0; seed < games; seed++) {
        final puzzle = InfectedComputerPuzzle(Random(seed));
        final (evacuee, warden) = cluesOf(puzzle);
        final loud = {
          for (final row in warden.traffic!)
            if (row.sentKbps > 1000) row.address,
        };
        final suspects = evacuee.computers!.where(
          (pc) => loud.contains(pc.address) && !pc.screen.startsWith('Backup'),
        );
        expect(suspects.single.id, puzzle.answerId);
      }
    });

    test('each player alone is left with two suspects', () {
      for (var seed = 0; seed < games; seed++) {
        final puzzle = InfectedComputerPuzzle(Random(seed));
        final (evacuee, warden) = cluesOf(puzzle);
        final infected = evacuee.computers!.firstWhere(
          (pc) => pc.id == puzzle.answerId,
        );
        expect(warden.traffic!.where((row) => row.sentKbps > 1000).length, 2);
        expect(
          evacuee.computers!.where((pc) => pc.screen == infected.screen).length,
          2,
        );
      }
    });
  });

  group('cafeteria', () {
    test('both screens together leave exactly one impossible badge', () {
      for (var seed = 0; seed < games; seed++) {
        final puzzle = FakeBadgePuzzle(Random(seed));
        final (evacuee, warden) = cluesOf(puzzle);
        final impossible = <String>[];
        badgeTrips(warden).forEach((badge, trip) {
          final walk = evacuee.walkTimes!.singleWhere(
            (walk) => trip.$2.containsAll([walk.from, walk.to]),
          );
          if (trip.$1 < walk.minutes) impossible.add(badge);
        });
        expect(impossible, [puzzle.answerId]);
      }
    });

    test('an honest badge is always at least as quick as the fake one', () {
      for (var seed = 0; seed < games; seed++) {
        final puzzle = FakeBadgePuzzle(Random(seed));
        final trips = badgeTrips(cluesOf(puzzle).$2);
        final fake = trips.remove(puzzle.answerId)!;
        expect(trips.values.any((trip) => trip.$1 <= fake.$1), isTrue);
      }
    });
  });
}
