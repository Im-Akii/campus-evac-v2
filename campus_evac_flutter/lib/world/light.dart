import 'dart:math' as math;

import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

/// The colour of the light in each room.
const Map<RoomId, Rgba> _lampColors = {
  RoomId.foyer: Rgba(1.0, 0.985, 0.95),
  RoomId.library: Rgba(1.0, 0.97, 0.92),
  RoomId.lab: Rgba(0.95, 1.0, 0.97),
  RoomId.cafeteria: Rgba(1.0, 0.98, 0.94),
  RoomId.yard: Rgba(0.90, 0.96, 0.95),
};

/// The size of a ceiling panel.
const double panelWidth = 1.5;
const double panelDepth = 0.6;

/// Where the ceiling panels are in each room. In the yard, where its lamps
/// stand and hang, out of the evacuee's way.
final Map<RoomId, List<vm.Vector3>> lamps = {
  for (final (id, columns, rows) in const [
    (RoomId.foyer, 2, 2),
    (RoomId.library, 3, 2),
    (RoomId.lab, 3, 2),
    (RoomId.cafeteria, 3, 2),
  ])
    id: [
      for (var column = 0; column < columns; column++)
        for (var row = 0; row < rows; row++)
          vm.Vector3(
            roomById(id).bounds.minX +
                roomById(id).bounds.width * (column + 0.5) / columns,
            wallHeight - 0.08,
            roomById(id).bounds.minZ +
                roomById(id).bounds.depth * (row + 0.5) / rows,
          ),
    ],
  RoomId.yard: [
    vm.Vector3(6.6, 2.9, -8.6),
    vm.Vector3(6.6, 2.9, -15.4),
    vm.Vector3(-0.6, 3.6, -18.7),
    vm.Vector3(-7.7, 3.6, -9),
    vm.Vector3(-7.7, 3.6, -15),
  ],
};

/// A piece of furniture that can stand between a lamp and a surface.
class _Blocker {
  _Blocker(Furniture item)
    : area = item.bounds,
      top = item.height,
      // Tables, desks and chairs mostly block light with their top.
      bottom = switch (item.kind) {
        FurnitureKind.table ||
        FurnitureKind.desk ||
        FurnitureKind.mailDesk => item.height - 0.08,
        FurnitureKind.chair => 0.4,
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
        if (roomAt(item.bounds.centerX, item.bounds.centerZ) == room.id)
          _Blocker(item),
    ],
};

final Map<RoomId, vm.Vector4> _lampLight = {
  for (final MapEntry(:key, :value) in _lampColors.entries)
    key: value.toLinearRgba(),
};

/// The light that reaches a point on a surface in [room].
vm.Vector3 lightAt(vm.Vector3 at, vm.Vector3 normal, RoomId room) {
  // Just off the surface, so that it does not shade itself.
  final x = at.x + normal.x * 0.06;
  final y = at.y + normal.y * 0.06;
  final z = at.z + normal.z * 0.06;
  final outdoors = room == RoomId.yard;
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
  direct *= (outdoors ? 3.2 : 1.25) / 3;

  // Corners get less of the light that bounces around a room.
  final area = roomById(room).bounds;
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
    near(y);
    if (!outdoors) near(wallHeight - y);
  }
  // Ceilings are out of the lamps' reach, but not of the pale walls'.
  final bounce =
      (outdoors
          ? 0.42
          : normal.y < -0.5
          ? 0.66
          : 0.34) *
      open;
  final light = _lampLight[room]!;
  return vm.Vector3(light.x, light.y, light.z) * (direct + bounce);
}
