import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:test/test.dart';

void main() {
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
}
