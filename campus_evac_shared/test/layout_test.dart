import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:test/test.dart';

import 'floor.dart';

void main() {
  test('rooms on the same floor do not overlap', () {
    for (final floor in const [0, 1]) {
      final here = rooms.where((room) => room.isOn(floor)).toList();
      for (final a in here) {
        for (final b in here) {
          if (a.id == b.id) continue;
          final overlap =
              a.bounds.minX < b.bounds.maxX &&
              b.bounds.minX < a.bounds.maxX &&
              a.bounds.minZ < b.bounds.maxZ &&
              b.bounds.minZ < a.bounds.maxZ;
          expect(overlap, isFalse, reason: '${a.id} and ${b.id}');
        }
      }
    }
  });

  test('every room is on the map once, with its doors in its own walls', () {
    expect({for (final room in rooms) room.id}, RoomId.values.toSet());
    expect({for (final door in doors) door.id}, DoorId.values.toSet());
    for (final door in doors) {
      for (final id in [door.from, door.to]) {
        final room = roomById(id);
        final area = room.bounds;
        expect(room.isOn(door.floor), isTrue, reason: '${door.id} and $id');
        final onEdge = door.alongX
            ? door.z == area.minZ || door.z == area.maxZ
            : door.x == area.minX || door.x == area.maxX;
        expect(onEdge, isTrue, reason: '${door.id} and $id');
        expect(area.contains(door.x, door.z), isTrue);
      }
    }
  });

  test('spawn and both assembly points can be stood on', () {
    expect(canStand(spawnX, spawnZ, {}), isTrue);
    for (final level in Level.values) {
      expect(canStand(assemblyX, level.assemblyZ, {}), isTrue);
      expect(roomAt(assemblyX, level.assemblyZ), level.exitRoom);
      expect(level.isOut(assemblyX, level.assemblyZ), isTrue);
    }
    // The courtyard is not the end of the last level.
    expect(Level.fightBack.isOut(assemblyX, courtyardAssemblyZ), isFalse);
  });

  test('a door is the only way from one room to the next', () {
    final all = DoorId.values.toSet();
    expect(reachable({}), {RoomId.foyer});
    expect(reachable(all), RoomId.values.toSet());
    for (final (shut, behind) in const [
      (DoorId.library, RoomId.library),
      (DoorId.lab, RoomId.lab),
      (DoorId.cafeteria, RoomId.cafeteria),
      (DoorId.staffRoom, RoomId.staffRoom),
      (DoorId.broadcast, RoomId.broadcast),
      (DoorId.serverRoom, RoomId.serverRoom),
      (DoorId.gym, RoomId.gym),
      (DoorId.mainGate, RoomId.gate),
    ]) {
      expect(reachable({...all}..remove(shut)), isNot(contains(behind)));
    }
    // Nobody gets outside before the front doors open.
    expect(
      reachable({...all}..remove(DoorId.front)).where((id) => id.isOutdoors),
      isEmpty,
    );
  });

  test('either staircase leads upstairs, and only a staircase does', () {
    final all = DoorId.values.toSet();
    for (final shut in const [DoorId.westStairs, DoorId.eastStairs]) {
      expect(reachable({...all}..remove(shut)), contains(RoomId.serverRoom));
    }
    expect(
      reachable({...all}..removeAll([DoorId.westStairs, DoorId.eastStairs])),
      isNot(contains(RoomId.upperHall)),
    );
  });

  test('the way to another room takes the shortest walk', () {
    List<DoorId>? way(RoomId from, RoomId to) => [
      ...?routeBetween(from, to)?.map((door) => door.id),
    ];
    expect(way(RoomId.lab, RoomId.lab), isEmpty);
    expect(way(RoomId.foyer, RoomId.library), [
      DoorId.hallWest,
      DoorId.library,
    ]);
    expect(way(RoomId.library, RoomId.cafeteria), [
      DoorId.library,
      DoorId.hallWest,
      DoorId.hallEast,
      DoorId.cafeteria,
    ]);
    expect(way(RoomId.library, RoomId.staffRoom), [
      DoorId.library,
      DoorId.westStairs,
      DoorId.upperWestStairs,
      DoorId.staffRoom,
    ]);
    expect(way(RoomId.cafeteria, RoomId.serverRoom), [
      DoorId.cafeteria,
      DoorId.eastStairs,
      DoorId.upperEastStairs,
      DoorId.serverRoom,
    ]);
    expect(
      routeBetween(RoomId.foyer, RoomId.staffRoom, usable: Level.lockdown.uses),
      isNull,
    );
  });

  test('the way upstairs keeps to the staircase that was chosen', () {
    for (final stairs in const [RoomId.westStairs, RoomId.eastStairs]) {
      final way = routeBetween(
        RoomId.library,
        RoomId.staffRoom,
        usable: (door) => isByStairs(door, stairs, from: RoomId.library),
      )!;
      expect(way.where((door) => door.joins(stairs)).length, 2);
    }
    // Nobody is sent back from the other one.
    final other = doorById(DoorId.upperWestStairs);
    expect(
      isByStairs(other, RoomId.eastStairs, from: RoomId.westStairs),
      isTrue,
    );
  });

  test('every room of a level can be reached without leaving the level', () {
    for (final level in Level.values) {
      for (final room in level.openRooms) {
        expect(
          routeBetween(RoomId.foyer, room, usable: level.uses),
          isNotNull,
          reason: '${level.label}: ${room.label}',
        );
      }
    }
    expect(Level.lockdown.openRooms, hasLength(7));
    expect(Level.blackout.openRooms, isNot(contains(RoomId.gym)));
    // Out across the grounds, without the stairs.
    expect(
      Level.fightBack.openRooms,
      containsAll([RoomId.gym, RoomId.field, RoomId.gate]),
    );
    expect(
      Level.fightBack.openRooms.where((id) => roomById(id).floor == 1),
      isEmpty,
    );
  });
}
