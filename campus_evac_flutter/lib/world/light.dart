import 'dart:math' as math;

import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

/// The colour of the light in a room.
Rgba _lampColor(RoomId room) => switch (room) {
  RoomId.foyer => const Rgba(1.0, 0.985, 0.95),
  RoomId.library => const Rgba(1.0, 0.97, 0.92),
  RoomId.lab || RoomId.serverRoom => const Rgba(0.95, 1.0, 0.97),
  RoomId.cafeteria || RoomId.staffRoom => const Rgba(1.0, 0.98, 0.94),
  _ when room.isOutdoors => const Rgba(1.0, 0.95, 0.86),
  _ when room.isCorridor || room.isStairs => const Rgba(0.98, 0.985, 0.95),
  _ => const Rgba(1.0, 0.985, 0.95),
};

/// The size of a ceiling panel.
const double panelWidth = 1.5;
const double panelDepth = 0.6;

/// Where the ceiling panels are in each room. In the courtyard, where its lamps
/// stand and hang.
final Map<RoomId, List<vm.Vector3>> lamps = {
  for (final room in rooms) room.id: _lampsIn(room),
};

List<vm.Vector3> _lampsIn(Room room) {
  final area = room.bounds;
  if (room.id == RoomId.yard) return courtyardLamps;
  // Next to the main gate, for the panel there.
  if (room.id == RoomId.field) return mainGateLamps;
  if (room.id.isOutdoors) return const [];
  if (room.id.isStairs) {
    final outer = area.centerX.sign * 28.5;
    final inner = area.centerX.sign * 25.5;
    return [
      vm.Vector3(outer, room.top - 0.08, -2.5),
      vm.Vector3(inner, room.top - 0.08, -2.5),
      vm.Vector3(area.centerX, room.top - 0.08, -7.6),
    ];
  }
  final columns = math.max(1, (area.width / 4.7).round());
  final rows = math.max(1, (area.depth / 5.2).round());
  return [
    for (var column = 0; column < columns; column++)
      for (var row = 0; row < rows; row++)
        vm.Vector3(
          area.minX + area.width * (column + 0.5) / columns,
          room.top - 0.08,
          area.minZ + area.depth * (row + 0.5) / rows,
        ),
  ];
}

/// On posts, on either side of the main gate.
final List<vm.Vector3> mainGateLamps = [
  vm.Vector3(-4.4, 3.6, 72.6),
  vm.Vector3(4.4, 3.6, 72.6),
];

/// Two at the front doors, and four on posts along the path.
final List<vm.Vector3> courtyardLamps = [
  vm.Vector3(-2.6, 3.1, 14.5),
  vm.Vector3(2.6, 3.1, 14.5),
  vm.Vector3(-7.6, 3.6, 19),
  vm.Vector3(7.6, 3.6, 19),
  vm.Vector3(-5, 3.6, 27.6),
  vm.Vector3(5, 3.6, 27.6),
];

/// A piece of furniture that can stand between a lamp and a surface.
class _Blocker {
  _Blocker(Furniture item)
    : area = item.bounds,
      top = item.floor * storeyHeight + item.height,
      // Tables, desks and chairs mostly block light with their top.
      bottom =
          item.floor * storeyHeight +
          switch (item.kind) {
            FurnitureKind.table ||
            FurnitureKind.desk ||
            FurnitureKind.mailDesk => item.height - 0.08,
            FurnitureKind.chair || FurnitureKind.bench => 0.4,
            FurnitureKind.tree => item.height * 0.5,
            _ => 0,
          };

  final Rect2 area;
  final double bottom;
  final double top;

  /// Whether this is in the way between a point and a lamp above it, which is
  /// ([dx], [dy], [dz]) away. Something is never in its own shadow, which
  /// would turn books and screens black.
  ///
  /// This runs a million times while loading, so it is written out in full.
  bool shades(double x, double y, double z, double dx, double dy, double dz) {
    if (y >= top || dy <= 0) return false;
    if (y >= bottom && area.contains(x, z)) return false;
    var enter = math.max(0.0, (bottom - y) / dy);
    var leave = math.min(1.0, (top - y) / dy);
    if (enter > leave) return false;
    if (dx.abs() < 1e-9) {
      if (x < area.minX || x > area.maxX) return false;
    } else {
      final a = (area.minX - x) / dx;
      final b = (area.maxX - x) / dx;
      enter = math.max(enter, math.min(a, b));
      leave = math.min(leave, math.max(a, b));
      if (enter > leave) return false;
    }
    if (dz.abs() < 1e-9) return z >= area.minZ && z <= area.maxZ;
    final a = (area.minZ - z) / dz;
    final b = (area.maxZ - z) / dz;
    return math.max(enter, math.min(a, b)) <= math.min(leave, math.max(a, b));
  }
}

final Map<RoomId, List<_Blocker>> _blockers = {
  for (final room in rooms)
    room.id: [
      for (final item in furniture)
        if (roomAt(
              item.bounds.centerX,
              item.bounds.centerZ,
              item.floor,
            ) ==
            room.id)
          _Blocker(item),
    ],
};

final Map<RoomId, vm.Vector4> _lampLight = {
  for (final room in RoomId.values) room: _lampColor(room).toLinearRgba(),
};

/// The light that reaches a point on a surface in [room].
vm.Vector3 lightAt(vm.Vector3 at, vm.Vector3 normal, RoomId room) {
  // Just off the surface, so that it does not shade itself.
  final x = at.x + normal.x * 0.06;
  final y = at.y + normal.y * 0.06;
  final z = at.z + normal.z * 0.06;
  final outdoors = room.isOutdoors;
  final blockers = _blockers[room]!;

  var direct = 0.0;
  for (final lamp in lamps[room]!) {
    final dy = lamp.y - 0.1 - y;
    final dz = lamp.z - z;
    // Several points along a lamp give shadows a soft edge.
    for (var along = -0.6; along < 0.7; along += 0.6) {
      final dx = lamp.x + along - x;
      final facing = normal.x * dx + normal.y * dy + normal.z * dz;
      if (facing <= 0) continue;
      var shaded = false;
      for (var i = 0; i < blockers.length && !shaded; i++) {
        shaded = blockers[i].shades(x, y, z, dx, dy, dz);
      }
      if (shaded) continue;
      final squared = dx * dx + dy * dy + dz * dz;
      direct += facing / (math.sqrt(squared) * (1 + 0.16 * squared));
    }
  }
  // The lamps of the gym hang higher, and are stronger.
  direct *=
      (outdoors
          ? 3.2
          : room == RoomId.gym
          ? 2.1
          : 1.25) /
      3;

  // Corners get less of the light that bounces around a room.
  final whole = roomById(room);
  final area = whole.bounds;
  var open = 1.0;
  void near(double distance) =>
      open *= 1 - 0.42 * math.exp(-math.max(0, distance) / 0.45);
  if (normal.x.abs() < 0.5 && !outdoors) {
    near(x - area.minX);
    near(area.maxX - x);
  }
  if (normal.z.abs() < 0.5 && !outdoors) {
    near(z - area.minZ);
    near(area.maxZ - z);
  }
  if (normal.y.abs() < 0.5) {
    near(y - whole.bottom);
    if (!outdoors) near(whole.top - y);
  }
  // Ceilings are out of the lamps' reach, but not of the pale walls'.
  final bounce =
      (outdoors
          ? 0.42
          : normal.y < -0.5
          ? 0.66
          : room.isStairs || room == RoomId.gym
          ? 0.52
          : 0.34) *
      open;
  final light = _lampLight[room]!;
  return vm.Vector3(light.x, light.y, light.z) * (direct + bounce);
}
