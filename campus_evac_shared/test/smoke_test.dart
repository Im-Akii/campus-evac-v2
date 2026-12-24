import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:test/test.dart';

void main() {
  SmokeSpread spread([RoomId from = RoomId.westCorridor]) =>
      SmokeSpread(from, open: Level.fightBack.openRooms);

  test('starts clear and only grows', () {
    final smoke = spread();
    final last = {for (final room in RoomId.values) room: 0.0};
    for (var t = 0; t < 900; t += 5) {
      for (final room in RoomId.values) {
        final now = smoke.thicknessIn(room);
        expect(now, inInclusiveRange(last[room]!, 1));
        last[room] = now;
      }
      smoke.tick(5, const {});
    }
  });

  test(
    'gets everywhere indoors in the end, but not where the air is clean',
    () {
      final smoke = spread()..tick(3000, const {});
      for (final room in RoomId.values) {
        expect(
          smoke.thicknessIn(room) > breathableSmoke,
          canFill(room),
          reason: room.label,
        );
      }
    },
  );

  test('stays inside the level', () {
    final smoke = SmokeSpread(
      RoomId.westCorridor,
      open: Level.lockdown.openRooms,
    )..tick(3000, DoorId.values.toSet());
    expect(smoke.thicknessIn(RoomId.cafeteria), greaterThan(0.5));
    expect(smoke.thicknessIn(RoomId.westStairs), 0);
  });

  test('passes an open door sooner than a closed one', () {
    final shut = spread()..tick(110, const {});
    final open = spread()..tick(110, {DoorId.hallWest});
    expect(shut.thicknessIn(RoomId.foyer), lessThan(0.02));
    expect(open.thicknessIn(RoomId.foyer), greaterThan(0.5));
  });

  test('one long tick is the same as many short ones', () {
    final long = spread()..tick(300, const {});
    final short = spread();
    for (var i = 0; i < 1500; i++) {
      short.tick(0.2, const {});
    }
    for (final room in RoomId.values) {
      expect(
        short.thicknessIn(room),
        closeTo(long.thicknessIn(room), 0.03),
        reason: room.label,
      );
    }
  });

  test('follows the team into a room they have secured', () {
    final smoke = spread(RoomId.eastStairs)
      ..tick(10, const {})
      ..follow(RoomId.library)
      ..tick(80, const {});
    expect(smoke.thicknessIn(RoomId.library), greaterThan(0.5));
    // Never outdoors.
    smoke
      ..follow(RoomId.yard)
      ..tick(200, const {});
    expect(smoke.thicknessIn(RoomId.yard), 0);
  });

  test('air drains in smoke, recovers in clean air, and is bounded', () {
    expect(airAfter(50, 0.9, 1), lessThan(50));
    expect(airAfter(50, breathableSmoke, 1), greaterThan(50));
    expect(airAfter(1, 1, 60), 0);
    expect(airAfter(99, 0, 60), fullAir);
  });
}
