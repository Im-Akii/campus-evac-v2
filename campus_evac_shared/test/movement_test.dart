import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:test/test.dart';

void main() {
  test('a closed door blocks and an open one does not', () {
    expect(isPathClear(0, 2, 0, -2, {}), isFalse);
    expect(isPathClear(0, 2, 0, -2, {DoorId.lab}), isTrue);
  });

  test('a huge move cannot jump a wall', () {
    final end = slideMove(spawnX, spawnZ, 500, 0, DoorId.values.toSet());
    expect(roomAt(end.x, end.z), RoomId.foyer);
  });

  test('sliding keeps moving along a wall', () {
    final end = slideMove(5.4, 5, 1, -1, {});
    expect(end.z, lessThan(4.2));
    expect(canStand(end.x, end.z, {}), isTrue);
  });

  test('a shoulder on the door frame slips through, but only if open', () {
    // The doorway is centred on z = 2 and leaves 0.65 m either side.
    for (final off in [0.7, -0.7, 1.0, -1.0]) {
      final through = slideMove(4.5, 2 + off, 3.5, 0, {DoorId.hallEast});
      expect(
        roomAt(through.x, through.z),
        RoomId.eastCorridor,
        reason: 'from $off',
      );
      final shut = slideMove(4.5, 2 + off, 3.5, 0, {});
      expect(roomAt(shut.x, shut.z), RoomId.foyer);
    }
  });

  test('walking straight at a plain wall does not drift sideways', () {
    final end = slideMove(-4.5, 7, -3, 0, {DoorId.hallWest});
    expect(end.z, 7);
    expect(roomAt(end.x, end.z), RoomId.foyer);
  });

  test('rejects positions that are not numbers', () {
    expect(canStand(double.nan, 0, {}), isFalse);
    expect(isPathClear(0, 12, double.infinity, 12, {}), isFalse);
  });
}
