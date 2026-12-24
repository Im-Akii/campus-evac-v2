import 'layout.dart';

/// Each staircase has two flights and a landing at the north end. The outer
/// flight climbs north from the ground floor. The inner one goes on south, up
/// to the first floor. So every spot in a staircase has one height.
const double stairFoot = -2;
const double stairLanding = -7.5;

/// Where the parapet between the flights is, counted from the middle of the
/// building.
const double stairMiddle = 27;

/// Which floor somebody on the stairs counts as being on. It changes on the
/// landing, the only place where the two flights meet.
int stairFloor(double x) => x.abs() > stairMiddle ? 0 : 1;

/// The height of the stairs here.
double stairHeight(double x, double z) {
  final up =
      ((stairFoot - z) / (stairFoot - stairLanding)).clamp(0.0, 1.0) *
      storeyHeight /
      2;
  return stairFloor(x) == 0 ? up : storeyHeight - up;
}

/// How high up the floor is where somebody stands.
double heightAt(double x, double z, int floor) =>
    roomAt(x, z, floor)?.isStairs ?? false
    ? stairHeight(x, z)
    : floor * storeyHeight;

/// The room holding a point in space, or null when it is in none.
RoomId? roomAround(double x, double y, double z) {
  final below = roomAt(x, z);
  // Halfway through the floor between the two storeys.
  if (y <= (wallHeight + storeyHeight) / 2) return below;
  final above = roomAt(x, z, 1);
  if (above != null || below == null) return above;
  return below.isOutdoors || below == RoomId.gym ? below : null;
}
