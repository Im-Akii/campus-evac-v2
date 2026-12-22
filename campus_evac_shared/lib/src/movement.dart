import 'dart:math' as math;

import 'layout.dart';

const double playerRadius = 0.35;
const double walkSpeed = 3.4;

/// Longest distance checked in one go. Shorter than a wall is thick, so a
/// fast move can never step over a wall.
const double _maxStep = 0.12;

/// How far off-centre a player can meet a corner and still slip round it.
const double _cornerSlip = 0.4;

/// Whether a player can stand here, given which doors are open.
bool canStand(double x, double z, Set<DoorId> openDoors) {
  if (!x.isFinite || !z.isFinite) return false;
  if (roomAt(x, z) == null) return false;
  for (final wall in walls) {
    if (wall.overlapsCircle(x, z, playerRadius)) return false;
  }
  for (final fence in fences) {
    if (fence.overlapsCircle(x, z, playerRadius)) return false;
  }
  for (final item in furniture) {
    if (item.bounds.overlapsCircle(x, z, playerRadius)) return false;
  }
  for (final door in doors) {
    if (openDoors.contains(door.id)) continue;
    if (door.bounds.overlapsCircle(x, z, playerRadius)) return false;
  }
  return true;
}

/// Moves a player, slides along anything solid, and slips round corners, so
/// catching a door frame with a shoulder does not stop them.
({double x, double z}) slideMove(
  double x,
  double z,
  double dx,
  double dz,
  Set<DoorId> openDoors,
) {
  final distance = math.sqrt(dx * dx + dz * dz);
  if (distance == 0 || !distance.isFinite) return (x: x, z: z);
  final steps = (distance / _maxStep).ceil();
  final stepX = dx / steps;
  final stepZ = dz / steps;
  for (var i = 0; i < steps; i++) {
    if (canStand(x + stepX, z + stepZ, openDoors)) {
      x += stepX;
      z += stepZ;
      continue;
    }
    final alongX = stepX.abs() >= stepZ.abs();
    final slideX = alongX ? stepX : 0.0;
    final slideZ = alongX ? 0.0 : stepZ;
    if (canStand(x + slideX, z + slideZ, openDoors)) {
      x += slideX;
      z += slideZ;
      continue;
    }
    // Walking mostly straight at something: look for a way past it.
    final slip = _slipSide(x, z, slideX, slideZ, openDoors);
    if (slip != 0) {
      final side = slip * distance / steps * 0.7;
      final sideX = alongX ? 0.0 : side;
      final sideZ = alongX ? side : 0.0;
      if (canStand(x + sideX, z + sideZ, openDoors)) {
        x += sideX;
        z += sideZ;
        continue;
      }
    }
    // Otherwise slide along it.
    final restX = alongX ? 0.0 : stepX;
    final restZ = alongX ? stepZ : 0.0;
    if (!canStand(x + restX, z + restZ, openDoors)) break;
    x += restX;
    z += restZ;
  }
  return (x: x, z: z);
}

/// Which side has room to pass just beyond a blocked step: 1, -1, or 0 for
/// neither. A step has only one of [stepX] and [stepZ].
int _slipSide(
  double x,
  double z,
  double stepX,
  double stepZ,
  Set<DoorId> openDoors,
) {
  for (final side in const [1, -1]) {
    final offX = stepX == 0 ? side * _cornerSlip : 0.0;
    final offZ = stepX == 0 ? 0.0 : side * _cornerSlip;
    if (canStand(x + offX + stepX, z + offZ + stepZ, openDoors)) return side;
  }
  return 0;
}

/// Whether the straight path between two points is clear. The server uses this
/// to refuse a client that reports walking through a wall or a locked door.
bool isPathClear(
  double fromX,
  double fromZ,
  double toX,
  double toZ,
  Set<DoorId> openDoors,
) {
  final dx = toX - fromX;
  final dz = toZ - fromZ;
  final distance = math.sqrt(dx * dx + dz * dz);
  if (!distance.isFinite) return false;
  final steps = math.max(1, (distance / _maxStep).ceil());
  for (var i = 1; i <= steps; i++) {
    final t = i / steps;
    if (!canStand(fromX + dx * t, fromZ + dz * t, openDoors)) return false;
  }
  return true;
}
