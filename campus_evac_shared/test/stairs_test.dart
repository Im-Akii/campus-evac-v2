import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:test/test.dart';

void main() {
  final all = DoorId.values.toSet();

  /// Walks from corner to corner and returns every spot on the way.
  List<Spot> walk(List<(double, double)> corners, {int floor = 0}) {
    var at = (x: corners.first.$1, z: corners.first.$2, floor: floor);
    final spots = [at];
    for (final (x, z) in corners.skip(1)) {
      for (var i = 0; i < 400; i++) {
        final dx = x - at.x;
        final dz = z - at.z;
        final left = dx.abs() + dz.abs();
        if (left < 0.02) break;
        final part = left < 0.1 ? 1.0 : 0.1 / left;
        at = slideMove(at.x, at.z, dx * part, dz * part, all, floor: at.floor);
        spots.add(at);
      }
    }
    return spots;
  }

  for (final side in const [-1.0, 1.0]) {
    test('the ${side < 0 ? 'west' : 'east'} stairs lead up and down', () {
      final up = walk([
        (side * 28.5, 2),
        (side * 28.5, -8.7),
        (side * 25.5, -8.7),
        (side * 25.5, 2),
      ]);
      expect(up.last.floor, 1);
      expect(up.last.z, closeTo(2, 0.1));
      expect(
        roomAt(up.last.x, up.last.z, 1),
        side < 0 ? RoomId.upperWest : RoomId.upperEast,
      );
      // Up all the way, without a jump.
      var height = 0.0;
      for (final spot in up) {
        final now = heightAt(spot.x, spot.z, spot.floor);
        expect(now, inInclusiveRange(height - 1e-9, height + 0.1));
        height = now;
      }
      expect(height, storeyHeight);

      final down = walk([
        (side * 25.5, 2),
        (side * 25.5, -8.7),
        (side * 28.5, -8.7),
        (side * 28.5, 2),
      ], floor: 1);
      expect(down.last.floor, 0);
      expect(down.last.z, closeTo(2, 0.1));
    });
  }

  test('nobody can say they are on the other floor', () {
    // In the west stairs, the outer flight belongs to the ground floor.
    expect(canStand(-28.5, -4, all), isTrue);
    expect(canStand(-28.5, -4, all, floor: 1), isFalse);
    expect(canStand(-25.5, -4, all), isFalse);
    expect(canStand(-25.5, -4, all, floor: 1), isTrue);
    // There is nothing above the courtyard.
    expect(canStand(0, 24, all, floor: 1), isFalse);
    expect(canStand(0, 24, all, floor: 2), isFalse);
  });

  test('a point in space belongs to the room around it', () {
    expect(roomAround(-18, 1, -5), RoomId.library);
    expect(roomAround(-18, 5, -5), RoomId.staffRoom);
    expect(roomAround(-28, 1, -5), RoomId.westStairs);
    expect(roomAround(-28, 6, -5), RoomId.westStairs);
    expect(roomAround(0, 1, 20), RoomId.yard);
  });
}
