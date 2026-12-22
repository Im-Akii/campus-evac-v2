import 'dart:math' as math;
import 'dart:typed_data';

import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

/// The lamp of each room. A lamp lights its own room only.
const Map<RoomId, Rgba> lampColors = {
  RoomId.foyer: Rgba(1.0, 0.95, 0.86),
  RoomId.library: Rgba(1.0, 0.91, 0.78),
  RoomId.lab: Rgba(0.84, 0.94, 1.0),
  RoomId.cafeteria: Rgba(1.0, 0.94, 0.84),
  RoomId.yard: Rgba(0.60, 0.72, 1.0),
};

/// Builds boxes whose light is worked out once, while loading, and stored in
/// the mesh. Nothing here moves, so lighting every pixel of every frame would
/// be wasted work. It also allows soft shadows for free.
class BakedMesh {
  BakedMesh([vm.Vector3? origin]) : origin = origin ?? vm.Vector3.zero();

  /// Where the finished node sits. Boxes are given in world positions.
  final vm.Vector3 origin;

  final List<double> _positions = [];
  final List<double> _colors = [];
  final List<int> _indices = [];

  /// The spacing between lit points, in metres.
  static const _grid = 0.4;

  /// Adds a box. A [glow] above zero ignores the lamps and shines by itself.
  void box(vm.Vector3 center, vm.Vector3 size, Rgba color, {double glow = 0}) {
    final paint = color.toLinearRgba();
    for (var axis = 0; axis < 3; axis++) {
      for (final side in const [-1.0, 1.0]) {
        _face(center, size, axis, side, paint, glow);
      }
    }
  }

  void _face(
    vm.Vector3 center,
    vm.Vector3 size,
    int axis,
    double side,
    vm.Vector4 paint,
    double glow,
  ) {
    final normal = vm.Vector3.zero()..[axis] = side;
    // u, v and the normal form a right-handed set, so faces wind outward.
    final uAxis = (axis + (side > 0 ? 1 : 2)) % 3;
    final vAxis = (axis + (side > 0 ? 2 : 1)) % 3;
    final columns = glow > 0 ? 1 : math.max(1, (size[uAxis] / _grid).ceil());
    final rows = glow > 0 ? 1 : math.max(1, (size[vAxis] / _grid).ceil());
    final first = _positions.length ~/ 3;
    for (var row = 0; row <= rows; row++) {
      for (var column = 0; column <= columns; column++) {
        final at = center.clone()
          ..[axis] += side * size[axis] / 2
          ..[uAxis] += (column / columns - 0.5) * size[uAxis]
          ..[vAxis] += (row / rows - 0.5) * size[vAxis];
        final light = glow > 0 ? vm.Vector3.all(glow) : _lightAt(at, normal);
        _positions.addAll([
          at.x - origin.x,
          at.y - origin.y,
          at.z - origin.z,
        ]);
        _colors.addAll([
          paint.x * light.x,
          paint.y * light.y,
          paint.z * light.z,
          1,
        ]);
      }
    }
    final stride = columns + 1;
    for (var row = 0; row < rows; row++) {
      for (var column = 0; column < columns; column++) {
        final a = first + row * stride + column;
        _indices.addAll([a, a + 1, a + stride + 1]);
        _indices.addAll([a, a + stride + 1, a + stride]);
      }
    }
  }

  Node build(Material material) => Node(
    mesh: Mesh(
      MeshGeometry.fromArrays(
        positions: Float32List.fromList(_positions),
        colors: Float32List.fromList(_colors),
        indices: _indices,
      ),
      material,
    ),
  )..position = origin;
}

vm.Vector3 _lightAt(vm.Vector3 at, vm.Vector3 normal) {
  // Just off the surface, so a wall belongs to the room it faces.
  final point = at + normal * 0.06;
  final room = rooms
      .where((room) => room.bounds.contains(point.x, point.z))
      .firstOrNull;
  if (room == null) return vm.Vector3.all(0.12);

  final outdoors = room.id == RoomId.yard;
  final bounds = room.bounds;
  final color = lampColors[room.id]!.toLinearRgba();
  final height = outdoors ? 5.2 : wallHeight - 0.35;

  // Several points along the lamp give shadows a soft edge.
  const samples = 7;
  var direct = 0.0;
  for (var i = 0; i < samples; i++) {
    final along = (i / (samples - 1) - 0.5) * 2;
    final lamp = vm.Vector3(
      bounds.centerX + along * 0.9,
      height,
      bounds.centerZ + (i.isEven ? 0.35 : -0.35),
    );
    final toLamp = lamp - point;
    final distance = toLamp.length;
    final facing = normal.dot(toLamp) / distance;
    if (facing <= 0 || _isShaded(point, lamp)) continue;
    direct += facing / (1 + 0.16 * distance * distance);
  }
  direct *= (outdoors ? 2.0 : 2.7) / samples;

  // Corners get less of the light that bounces around a room.
  var open = 1.0;
  void near(double distance) =>
      open *= 1 - 0.42 * math.exp(-math.max(0, distance) / 0.45);
  if (normal.x == 0) {
    near(point.x - bounds.minX);
    near(bounds.maxX - point.x);
  }
  if (normal.z == 0) {
    near(point.z - bounds.minZ);
    near(bounds.maxZ - point.z);
  }
  if (normal.y == 0) {
    near(point.y);
    if (!outdoors) near(wallHeight - point.y);
  }
  final bounce = (outdoors ? 0.20 : 0.30) * open;
  return vm.Vector3(color.x, color.y, color.z) * (direct + bounce);
}

bool _isShaded(vm.Vector3 from, vm.Vector3 to) {
  for (final item in furniture) {
    final top = item.height;
    // Tables and desks only block light with their top.
    final open =
        item.kind == FurnitureKind.table || item.kind == FurnitureKind.desk;
    final bottom = open ? top - 0.06 : 0.0;
    // Books and boards inside a shelf are not in its own shadow.
    final inside =
        item.bounds.contains(from.x, from.z) &&
        from.y >= bottom &&
        from.y <= top;
    if (!inside && _crosses(from, to, item.bounds, bottom, top)) return true;
  }
  return false;
}

/// Whether the line between two points passes through a box.
bool _crosses(
  vm.Vector3 from,
  vm.Vector3 to,
  Rect2 bounds,
  double bottom,
  double top,
) {
  var enter = 0.0;
  var leave = 1.0;
  for (final (start, end, low, high) in [
    (from.x, to.x, bounds.minX, bounds.maxX),
    (from.y, to.y, bottom, top),
    (from.z, to.z, bounds.minZ, bounds.maxZ),
  ]) {
    final travel = end - start;
    if (travel.abs() < 1e-9) {
      if (start < low || start > high) return false;
      continue;
    }
    final a = (low - start) / travel;
    final b = (high - start) / travel;
    enter = math.max(enter, math.min(a, b));
    leave = math.min(leave, math.max(a, b));
    if (enter > leave) return false;
  }
  return true;
}
