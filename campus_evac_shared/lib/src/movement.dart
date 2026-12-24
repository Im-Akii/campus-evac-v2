import 'dart:math' as math;

import 'layout.dart';
import 'stairs.dart';

const double playerRadius = 0.35;
const double walkSpeed = 3.4;
const double runSpeed = 5.4;

/// Longest distance checked in one go. Shorter than a wall is thick, so a
/// fast move can never step over a wall.
const double _maxStep = 0.12;

/// How far off-centre a player can meet a corner and still slip round it.
const double _cornerSlip = 0.4;

/// A place on the campus where somebody can be.
typedef Spot = ({double x, double z, int floor});

/// Whether a player can stand here, given which doors are open.
bool canStand(double x, double z, Set<DoorId> openDoors, {int floor = 0}) {
  if (!x.isFinite || !z.isFinite || floor < 0 || floor > 1) return false;
  final room = roomAt(x, z, floor);
  if (room == null) return false;
  if (room.isStairs && stairFloor(x) != floor) return false;
  for (final solid in solids[floor]) {
    if (solid.overlapsCircle(x, z, playerRadius)) return false;
  }
  for (final door in doors) {
    if (door.floor != floor || openDoors.contains(door.id)) continue;
    if (door.bounds.overlapsCircle(x, z, playerRadius)) return false;
  }
  return true;
}

/// The floor somebody is on after a step from [floor] to here. It only changes
/// on the landing of a staircase.
int floorAfter(double x, double z, int floor) =>
    roomAt(x, z, floor)?.isStairs ?? false ? stairFloor(x) : floor;

/// Moves a player, slides along anything solid, and slips round corners, so
/// catching a door frame with a shoulder does not stop them.
Spot slideMove(
  double x,
  double z,
  double dx,
  double dz,
  Set<DoorId> openDoors, {
  int floor = 0,
}) {
  final distance = math.sqrt(dx * dx + dz * dz);
  if (distance == 0 || !distance.isFinite) return (x: x, z: z, floor: floor);
  bool step(double byX, double byZ) {
    final next = floorAfter(x + byX, z + byZ, floor);
    if (!canStand(x + byX, z + byZ, openDoors, floor: next)) return false;
    x += byX;
    z += byZ;
    floor = next;
    return true;
  }

  final steps = (distance / _maxStep).ceil();
  final stepX = dx / steps;
  final stepZ = dz / steps;
  for (var i = 0; i < steps; i++) {
    if (step(stepX, stepZ)) continue;
    final alongX = stepX.abs() >= stepZ.abs();
    final slideX = alongX ? stepX : 0.0;
    final slideZ = alongX ? 0.0 : stepZ;
    if (step(slideX, slideZ)) continue;
    // Walking mostly straight at something: look for a way past it.
    final slip = _slipSide(x, z, slideX, slideZ, openDoors, floor);
    if (slip != 0) {
      final side = slip * distance / steps * 0.7;
      if (step(alongX ? 0.0 : side, alongX ? side : 0.0)) continue;
    }
    // Otherwise slide along it.
    if (!step(alongX ? 0.0 : stepX, alongX ? stepZ : 0.0)) break;
  }
  return (x: x, z: z, floor: floor);
}

/// Which side has room to pass just beyond a blocked step: 1, -1, or 0 for
/// neither. A step has only one of [stepX] and [stepZ].
int _slipSide(
  double x,
  double z,
  double stepX,
  double stepZ,
  Set<DoorId> openDoors,
  int floor,
) {
  for (final side in const [1, -1]) {
    final offX = stepX == 0 ? side * _cornerSlip : 0.0;
    final offZ = stepX == 0 ? 0.0 : side * _cornerSlip;
    if (canStand(x + offX + stepX, z + offZ + stepZ, openDoors, floor: floor)) {
      return side;
    }
  }
  return 0;
}

/// Whether the straight path between two points is clear, and the floor it
/// ends on.
int? floorAlongPath(
  double fromX,
  double fromZ,
  double toX,
  double toZ,
  Set<DoorId> openDoors, {
  int floor = 0,
}) {
  final dx = toX - fromX;
  final dz = toZ - fromZ;
  final distance = math.sqrt(dx * dx + dz * dz);
  if (!distance.isFinite) return null;
  final steps = math.max(1, (distance / _maxStep).ceil());
  for (var i = 1; i <= steps; i++) {
    final x = fromX + dx * i / steps;
    final z = fromZ + dz * i / steps;
    floor = floorAfter(x, z, floor);
    if (!canStand(x, z, openDoors, floor: floor)) return null;
  }
  return floor;
}

/// Whether the straight path between two points is clear.
bool isPathClear(
  double fromX,
  double fromZ,
  double toX,
  double toZ,
  Set<DoorId> openDoors, {
  int floor = 0,
}) => floorAlongPath(fromX, fromZ, toX, toZ, openDoors, floor: floor) != null;
