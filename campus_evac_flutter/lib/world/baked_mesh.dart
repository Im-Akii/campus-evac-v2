import 'dart:math' as math;
import 'dart:typed_data';

import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'light.dart';

typedef _Light =
    vm.Vector3 Function(vm.Vector3 at, vm.Vector3 normal, RoomId room);

/// Builds simple shapes whose light is worked out once, while loading, and
/// stored in the mesh. Lighting every pixel of every frame would be wasted
/// work, and this way soft shadows are free.
///
/// Each face goes into the mesh of the room it looks into. Faces that look
/// into no room can never be seen and are left out.
class MeshBaker {
  /// Shapes that stay where they are, anywhere on the campus. With [tile], a
  /// picture on their material repeats every so many metres.
  /// [only] leaves out what is in other rooms, and [grid] is the spacing
  /// between lit points, in metres.
  MeshBaker({this.tile = 1, this.only, this.grid = 0.5})
    : origin = vm.Vector3.zero(),
      _room = null,
      _light = lightAt;

  /// Shapes that move together, lit as if they stay at [origin] in [room].
  /// Their positions are still given as places on the campus.
  MeshBaker.moving(this.origin, RoomId room)
    : tile = 1,
      only = null,
      grid = 0.5,
      _room = room,
      _light = lightAt;

  /// Shapes that go from place to place or are far away, with plain light
  /// from above.
  MeshBaker.plain([this._room = RoomId.yard])
    : origin = vm.Vector3.zero(),
      tile = 1,
      only = null,
      grid = 0.5,
      _light = _plainLight;

  final double tile;
  final Set<RoomId>? only;
  final double grid;

  /// Added to every height, to furnish an upper floor like the ground floor.
  double lift = 0;

  /// Where the finished node sits.
  final vm.Vector3 origin;
  final RoomId? _room;
  final _Light _light;
  final Map<RoomId, _Buffer> _buffers = {};

  static vm.Vector3 _plainLight(vm.Vector3 at, vm.Vector3 normal, RoomId _) =>
      vm.Vector3.all(0.62 + 0.3 * normal.y + 0.1 * normal.x + 0.05 * normal.z);

  /// Adds a box. A [glow] above zero ignores the lamps and shines by itself.
  /// [paintIn] can give it another colour in some rooms, or null to leave its
  /// faces out there.
  void box(
    vm.Vector3 middle,
    vm.Vector3 size,
    Rgba color, {
    double glow = 0,
    Rgba? Function(RoomId room)? paintIn,
  }) {
    final center = middle + vm.Vector3(0, lift, 0);
    for (var axis = 0; axis < 3; axis++) {
      for (final side in const [-1.0, 1.0]) {
        // Nobody can look at something from under the floor.
        final below = axis == 1 && side < 0 && center.y - size.y / 2 < 0.001;
        if (below) continue;
        final normal = vm.Vector3.zero()..[axis] = side;
        // u, v and the normal form a right-handed set, so faces wind outward.
        final uAxis = (axis + (side > 0 ? 1 : 2)) % 3;
        final vAxis = (axis + (side > 0 ? 2 : 1)) % 3;
        final corner = center.clone()
          ..[axis] += side * size[axis] / 2
          ..[uAxis] -= size[uAxis] / 2
          ..[vAxis] -= size[vAxis] / 2;
        _face(
          corner,
          vm.Vector3.zero()..[uAxis] = size[uAxis],
          vm.Vector3.zero()..[vAxis] = size[vAxis],
          normal,
          paintIn ?? (_) => color,
          glow,
        );
      }
    }
  }

  /// Adds a floor, or with [faceDown] a ceiling, that covers [area].
  void sheet(Rect2 area, double y, Rgba color, {bool faceDown = false}) {
    final across = vm.Vector3(area.width, 0, 0);
    final along = vm.Vector3(0, 0, area.depth);
    _face(
      vm.Vector3(area.minX, y, area.minZ),
      faceDown ? across : along,
      faceDown ? along : across,
      vm.Vector3(0, faceDown ? -1 : 1, 0),
      (_) => color,
      0,
    );
  }

  /// Adds an upright shape with flat sides, such as a pot, a post or, with no
  /// [topRadius], a cone.
  void prism(
    vm.Vector3 foot, {
    required double radius,
    double? topRadius,
    required double height,
    int sides = 8,
    required Rgba color,
    double glow = 0,
  }) {
    final top = topRadius ?? radius;
    final base = foot + vm.Vector3(0, lift, 0);
    final paint = color.toLinearRgba();
    final room = _room ?? roomAround(base.x, base.y, base.z);
    if (room == null || !(only?.contains(room) ?? true)) return;
    final buffer = _buffers.putIfAbsent(room, _Buffer.new);
    vm.Vector3 rim(int i, double radius, double y) {
      final angle = i * 2 * math.pi / sides;
      return base +
          vm.Vector3(math.sin(angle) * radius, y, math.cos(angle) * radius);
    }

    int vertex(vm.Vector3 at, vm.Vector3 normal) => buffer.vertex(
      at - origin,
      paint,
      glow > 0 ? vm.Vector3.all(glow) : _light(at, normal, room),
      (0, 0),
    );

    for (var i = 0; i < sides; i++) {
      final middle = (i + 0.5) * 2 * math.pi / sides;
      final normal = vm.Vector3(
        math.sin(middle),
        (radius - top) / height,
        math.cos(middle),
      )..normalize();
      final a = vertex(rim(i, radius, 0), normal);
      final b = vertex(rim(i + 1, radius, 0), normal);
      final c = vertex(rim(i + 1, top, height), normal);
      final d = vertex(rim(i, top, height), normal);
      buffer.indices.addAll([a, b, c, a, c, d]);
    }
    if (top <= 0) return;
    final up = vm.Vector3(0, 1, 0);
    final center = vertex(base + vm.Vector3(0, height, 0), up);
    for (var i = 0; i < sides; i++) {
      buffer.indices.addAll([
        center,
        vertex(rim(i, top, height), up),
        vertex(rim(i + 1, top, height), up),
      ]);
    }
  }

  void _face(
    vm.Vector3 corner,
    vm.Vector3 u,
    vm.Vector3 v,
    vm.Vector3 normal,
    Rgba? Function(RoomId room) paintIn,
    double glow,
  ) {
    if (!_isWanted(corner, u, v, normal)) return;

    // Plain light is the same all over a face.
    int cells(double length) =>
        _light == lightAt ? math.max(1, (length / grid).ceil()) : 1;
    final columns = cells(u.length);
    final rows = cells(v.length);
    vm.Vector3 at(double column, double row) =>
        corner + u * (column / columns) + v * (row / rows);

    // Small faces are too small for the light to differ from end to end.
    final small = rows == 1 && columns == 1;
    (double, double) picture(vm.Vector3 at) => switch (normal) {
      _ when normal.y != 0 => (at.x / tile, at.z / tile),
      _ when normal.x != 0 => (at.z / tile, at.y / tile),
      _ => (at.x / tile, at.y / tile),
    };

    // The vertices of this face so far, per room.
    final made = <RoomId, Map<int, int>>{};
    for (var row = 0; row < rows; row++) {
      for (var column = 0; column < columns; column++) {
        final middle = at(column + 0.5, row + 0.5) + normal * 0.06;
        final room = _room ?? roomAround(middle.x, middle.y, middle.z);
        if (room == null || !(only?.contains(room) ?? true)) continue;
        final color = paintIn(room);
        if (color == null) continue;
        final paint = color.toLinearRgba();
        final buffer = _buffers.putIfAbsent(room, _Buffer.new);
        final vertices = made.putIfAbsent(room, () => {});
        final even = glow > 0
            ? vm.Vector3.all(glow)
            : small
            ? _light(at(0.5, 0.5), normal, room)
            : null;
        int vertex(int column, int row) =>
            vertices.putIfAbsent(row * (columns + 1) + column, () {
              final point = at(column.toDouble(), row.toDouble());
              return buffer.vertex(
                point - origin,
                paint,
                even ?? _light(point, normal, room),
                picture(point),
              );
            });

        final a = vertex(column, row);
        final b = vertex(column + 1, row);
        final c = vertex(column + 1, row + 1);
        final d = vertex(column, row + 1);
        buffer.indices.addAll([a, b, c, a, c, d]);
      }
    }
  }

  /// Whether some of a face can be inside one of the rooms this is [only] for.
  bool _isWanted(
    vm.Vector3 corner,
    vm.Vector3 u,
    vm.Vector3 v,
    vm.Vector3 normal,
  ) {
    final only = this.only;
    if (only == null) return true;
    final x = corner.x + normal.x * 0.06;
    final z = corner.z + normal.z * 0.06;
    final width = u.x + v.x;
    final depth = u.z + v.z;
    for (final id in only) {
      final area = roomById(id).bounds;
      if (x <= area.maxX &&
          x + width >= area.minX &&
          z <= area.maxZ &&
          z + depth >= area.minZ) {
        return true;
      }
    }
    return false;
  }

  /// One node per room.
  Map<RoomId, Node> build(Material Function(RoomId room) material) => {
    for (final MapEntry(key: room, value: buffer) in _buffers.entries)
      room: buffer.build(material(room))..position = origin,
  };

  /// Everything as one node, for shapes that move.
  Node buildOne(Material material) =>
      _buffers.values.single.build(material)..position = origin;
}

class _Buffer {
  final List<double> positions = [];
  final List<double> colors = [];
  final List<double> texCoords = [];
  final List<int> indices = [];

  int vertex(
    vm.Vector3 at,
    vm.Vector4 paint,
    vm.Vector3 light,
    (double, double) picture,
  ) {
    positions.addAll([at.x, at.y, at.z]);
    colors.addAll([
      paint.x * light.x,
      paint.y * light.y,
      paint.z * light.z,
      1,
    ]);
    texCoords.addAll([picture.$1, picture.$2]);
    return positions.length ~/ 3 - 1;
  }

  Node build(Material material) => Node(
    mesh: Mesh(
      MeshGeometry.fromArrays(
        positions: Float32List.fromList(positions),
        colors: Float32List.fromList(colors),
        texCoords: Float32List.fromList(texCoords),
        indices: indices,
        retainCpuData: false,
      ),
      material,
    ),
  );
}
