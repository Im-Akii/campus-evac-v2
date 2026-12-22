import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:test/test.dart';

/// Flood-fills the floor on a grid and returns the rooms that can be reached.
Set<RoomId> reachable(Set<DoorId> open, {double step = 0.2}) {
  final seen = <(int, int)>{(0, 0)};
  final queue = <(int, int)>[(0, 0)];
  final found = <RoomId>{};
  while (queue.isNotEmpty) {
    final (i, j) = queue.removeLast();
    final x = spawnX + i * step;
    final z = spawnZ + j * step;
    found.add(roomAt(x, z)!);
    for (final next in [(i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)]) {
      if (seen.contains(next)) continue;
      final nx = spawnX + next.$1 * step;
      final nz = spawnZ + next.$2 * step;
      if (!isPathClear(x, z, nx, nz, open)) continue;
      seen.add(next);
      queue.add(next);
    }
  }
  return found;
}

void main() {
  group('layout', () {
    test('rooms do not overlap', () {
      for (final a in rooms) {
        for (final b in rooms) {
          if (a.id == b.id) continue;
          final overlap =
              a.bounds.minX < b.bounds.maxX &&
              b.bounds.minX < a.bounds.maxX &&
              a.bounds.minZ < b.bounds.maxZ &&
              b.bounds.minZ < a.bounds.maxZ;
          expect(overlap, isFalse, reason: '${a.id} and ${b.id}');
        }
      }
    });

    test('spawn, terminals and the assembly point can be stood on', () {
      expect(canStand(spawnX, spawnZ, {}), isTrue);
      expect(canStand(assemblyX, assemblyZ, {}), isTrue);
      for (final t in terminals) {
        expect(canStand(t.x, t.z, {}), isTrue, reason: '${t.room}');
        expect(roomAt(t.x, t.z), t.room);
      }
    });

    test('each solved room opens exactly the next one', () {
      final open = {DoorId.foyerLibrary};
      expect(reachable(open), {RoomId.foyer, RoomId.library});
      open.add(DoorId.libraryLab);
      expect(reachable(open), {RoomId.foyer, RoomId.library, RoomId.lab});
      open.add(DoorId.labCafeteria);
      expect(reachable(open), isNot(contains(RoomId.yard)));
      open.add(DoorId.cafeteriaYard);
      expect(reachable(open), RoomId.values.toSet());
    });
  });

  group('movement', () {
    test('a closed door blocks and an open one does not', () {
      expect(isPathClear(5, 0, 9, 0, {}), isFalse);
      expect(isPathClear(5, 0, 9, 0, {DoorId.libraryLab}), isTrue);
    });

    test('a huge move cannot jump a wall', () {
      final end = slideMove(spawnX, spawnZ, 500, 0, DoorId.values.toSet());
      expect(roomAt(end.x, end.z), RoomId.foyer);
    });

    test('sliding keeps moving along a wall', () {
      final end = slideMove(3.4, 12, 1, -1, {});
      expect(end.z, lessThan(11.2));
      expect(canStand(end.x, end.z, {}), isTrue);
    });

    test('a shoulder on the door frame slips through, but only if open', () {
      // The lab door is centred on z = 0 and leaves 0.65 m either side.
      for (final z in [0.7, -0.7, 1.0, -1.0]) {
        final through = slideMove(5.5, z, 3.5, 0, {DoorId.libraryLab});
        expect(roomAt(through.x, through.z), RoomId.lab, reason: 'from $z');
        final shut = slideMove(5.5, z, 3.5, 0, {});
        expect(roomAt(shut.x, shut.z), RoomId.library);
      }
    });

    test('walking straight at a plain wall does not drift sideways', () {
      final end = slideMove(5.5, 3, 3, 0, {DoorId.libraryLab});
      expect(end.z, 3);
      expect(roomAt(end.x, end.z), RoomId.library);
    });

    test('rejects positions that are not numbers', () {
      expect(canStand(double.nan, 0, {}), isFalse);
      expect(isPathClear(0, 12, double.infinity, 12, {}), isFalse);
    });
  });

  group('smoke', () {
    test('starts clear, only grows, and stays within its peak', () {
      for (final room in RoomId.values) {
        var last = 0.0;
        expect(smokeIn(room, 0), 0);
        for (var t = 0.0; t < 600; t += 5) {
          final now = smokeIn(room, t);
          expect(now, greaterThanOrEqualTo(last));
          expect(now, lessThanOrEqualTo(smokeProfiles[room]!.peak));
          last = now;
        }
      }
    });

    test('every indoor room fills and the yard never does', () {
      for (final room in RoomId.values) {
        expect(smokeIn(room, 600) > breathableSmoke, room != RoomId.yard);
      }
    });

    test('a penalty brings smoke closer', () {
      expect(
        smokeIn(RoomId.library, 100 + 40),
        greaterThan(smokeIn(RoomId.library, 100)),
      );
    });

    test('air drains in smoke, recovers in clean air, and is bounded', () {
      expect(airAfter(50, 0.9, 1), lessThan(50));
      expect(airAfter(50, 0, 1), greaterThan(50));
      expect(airAfter(1, 1, 60), 0);
      expect(airAfter(99, 0, 60), fullAir);
    });
  });
}
