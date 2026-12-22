import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:test/test.dart';

import 'floor.dart';

void main() {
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

  test('spawn and the assembly point can be stood on', () {
    expect(canStand(spawnX, spawnZ, {}), isTrue);
    expect(canStand(assemblyX, assemblyZ, {}), isTrue);
  });

  test('each door opens exactly the next room, and the gate the way out', () {
    final open = <DoorId>{};
    for (final (i, room) in RoomId.values.indexed) {
      expect(reachable(open), RoomId.values.sublist(0, i + 1).toSet());
      open.add(exitOf(room).id);
    }
    bool escapes(Set<DoorId> open) =>
        spotsReachable(open).any((spot) => isAtAssemblyPoint(spot.$1, spot.$2));
    expect(escapes(DoorId.values.toSet()), isTrue);
    expect(escapes(DoorId.values.toSet()..remove(DoorId.yardGate)), isFalse);
  });

  test('there is always a next door on the way to another room', () {
    expect(doorTowards(RoomId.lab, RoomId.lab), isNull);
    expect(
      doorTowards(RoomId.foyer, RoomId.cafeteria)!.id,
      DoorId.foyerLibrary,
    );
    expect(doorTowards(RoomId.library, RoomId.lab)!.id, DoorId.libraryLab);
    expect(
      doorTowards(RoomId.cafeteria, RoomId.library)!.id,
      DoorId.labCafeteria,
    );
  });
}
