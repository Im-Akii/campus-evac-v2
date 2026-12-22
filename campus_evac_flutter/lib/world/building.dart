import 'dart:math' as math;
import 'dart:typed_data';

import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'baked_mesh.dart';
import 'furnishings.dart';
import 'light.dart';
import 'signs.dart';

/// The colours of the building.
abstract final class Finish {
  static const wall = Rgba(0.87, 0.84, 0.78);
  static const trim = Rgba(0.17, 0.33, 0.24);
  static const band = Rgba(0.30, 0.49, 0.37);
  static const floor = Rgba(0.50, 0.62, 0.53);
  static const ceiling = Rgba(0.86, 0.84, 0.79);
  static const facade = Rgba(0.60, 0.63, 0.58);
  static const dark = Rgba(0.15, 0.18, 0.17);
  static const steel = Rgba(0.45, 0.49, 0.48);
  static const top = Rgba(0.85, 0.82, 0.76);
  static const chair = Rgba(0.22, 0.44, 0.32);
  static const grass = Rgba(0.40, 0.52, 0.39);
  static const leaves = Rgba(0.27, 0.50, 0.27);
  static const red = Rgba(0.72, 0.20, 0.16);
}

/// Which way a surface on this side faces.
vm.Vector3 facing(Side side) => switch (side) {
  Side.north => vm.Vector3(0, 0, -1),
  Side.south => vm.Vector3(0, 0, 1),
  Side.west => vm.Vector3(-1, 0, 0),
  Side.east => vm.Vector3(1, 0, 0),
};

/// A box around part of the floor, from [bottom] to [top].
extension BoxOn on MeshBaker {
  void block(
    Rect2 area,
    double bottom,
    double top,
    Rgba color, {
    double glow = 0,
    double grow = 0,
    Rgba? Function(RoomId room)? paintIn,
  }) => box(
    vm.Vector3(area.centerX, (bottom + top) / 2, area.centerZ),
    vm.Vector3(area.width + grow, top - bottom, area.depth + grow),
    color,
    glow: glow,
    paintIn: paintIn,
  );
}

void buildFloors(MeshBaker floors) {
  for (final room in rooms) {
    if (room.id == RoomId.yard) continue;
    floors.sheet(room.bounds, 0, Finish.floor);
  }
}

void buildCeilings(MeshBaker ceilings) {
  for (final room in rooms) {
    if (room.id == RoomId.yard) continue;
    ceilings.sheet(room.bounds, wallHeight, Finish.ceiling, faceDown: true);
  }
}

/// The part of [area] inside [room], or null when it is all outside.
Rect2? _within(Rect2 area, RoomId room, {double grow = 0}) {
  final bounds = roomById(room).bounds;
  final part = Rect2(
    math.max(area.minX - grow, bounds.minX),
    math.max(area.minZ - grow, bounds.minZ),
    math.min(area.maxX + grow, bounds.maxX),
    math.min(area.maxZ + grow, bounds.maxZ),
  );
  return part.width > 0 && part.depth > 0 ? part : null;
}

/// Walls with their trims, door frames, lamps and windows.
void buildWalls(MeshBaker mesh) {
  Rgba wallIn(RoomId room) => room == RoomId.yard ? Finish.facade : Finish.wall;

  for (final wall in walls) {
    mesh.block(wall, 0, wallHeight, Finish.wall, paintIn: wallIn);
    for (final room in RoomId.values) {
      final trim = _within(wall, room, grow: 0.025);
      if (trim == null || room == RoomId.yard) continue;
      mesh.block(trim, 0, 0.24, Finish.trim);
      if (room != RoomId.lab) continue;
      mesh.block(_within(wall, room, grow: 0.01)!, 0.24, 1.2, Finish.band);
    }
  }

  for (final door in doors) {
    if (door.id == DoorId.yardGate) continue;
    mesh.block(
      door.bounds,
      doorHeight,
      wallHeight,
      Finish.wall,
      paintIn: wallIn,
    );
    const post = 0.1;
    const reveal = wallThickness / 2 + 0.05;
    for (final side in const [-1, 1]) {
      final at = side * (doorWidth / 2 + post / 2 - 0.03);
      mesh.block(
        door.alongX
            ? Rect2(
                door.x + at - post / 2,
                door.z - reveal,
                door.x + at + post / 2,
                door.z + reveal,
              )
            : Rect2(
                door.x - reveal,
                door.z + at - post / 2,
                door.x + reveal,
                door.z + at + post / 2,
              ),
        0,
        doorHeight + post,
        Finish.trim,
      );
    }
    mesh.block(
      door.alongX
          ? Rect2(
              door.x - doorWidth / 2,
              door.z - reveal,
              door.x + doorWidth / 2,
              door.z + reveal,
            )
          : Rect2(
              door.x - reveal,
              door.z - doorWidth / 2,
              door.x + reveal,
              door.z + doorWidth / 2,
            ),
      doorHeight - 0.02,
      doorHeight + post,
      Finish.trim,
    );
  }

  for (final MapEntry(key: room, value: lights) in lamps.entries) {
    if (room == RoomId.yard) continue;
    for (final lamp in lights) {
      mesh.box(
        lamp + vm.Vector3(0, 0.05, 0),
        vm.Vector3(panelWidth, 0.06, panelDepth),
        const Rgba(1, 0.99, 0.95),
        glow: 1.7,
      );
    }
  }

  // Shallow columns, thin enough to walk along.
  const wide = 0.5;
  const deep = 0.16;
  void column(double x, double z, Side side) {
    final along = side == Side.north || side == Side.south;
    final out = facing(side) * (deep / 2);
    final cx = x + out.x;
    final cz = z + out.z;
    final area = Rect2(
      cx - (along ? wide : deep) / 2,
      cz - (along ? deep : wide) / 2,
      cx + (along ? wide : deep) / 2,
      cz + (along ? deep : wide) / 2,
    );
    mesh
      ..block(area, 0, wallHeight, Finish.wall)
      ..block(area, 0, 0.34, Finish.trim, grow: 0.05);
  }

  const face = wallThickness / 2;
  column(-3.55, 6 + face, Side.south);
  column(3.5, 6 + face, Side.south);
  column(4 - face, 11.3, Side.west);
  column(-0.9, -6 + face, Side.south);
  column(5.0, -6 + face, Side.south);
  column(7 - face, -3.4, Side.west);
  column(7 - face, 3.4, Side.west);
  column(-7 + face, 1.4, Side.east);
  column(9.6, -6 + face, Side.south);
  column(16.6, -6 + face, Side.south);
  column(19 - face, 3.4, Side.west);
  column(9.4, -18 + face, Side.south);
  column(14.7, -18 + face, Side.south);
  column(7 + face, -8.9, Side.east);
  column(7 + face, -16.7, Side.east);

  _buildFacade(mesh);
  _buildLabWindows(mesh);
  _buildShutter(mesh);
}

/// Windows of the library and the cafeteria, seen from the yard.
void _buildFacade(MeshBaker mesh) {
  void window(double x, double z, Side side, bool lit) {
    final along = side == Side.north || side == Side.south;
    void part(
      double left,
      double low,
      double right,
      double high,
      double out,
      Rgba color, [
      double glow = 0,
    ]) {
      final near = facing(side) * out;
      mesh.block(
        along
            ? Rect2(
                x + left,
                math.min(z, z + near.z),
                x + right,
                math.max(z, z + near.z),
              )
            : Rect2(
                math.min(x, x + near.x),
                z + left,
                math.max(x, x + near.x),
                z + right,
              ),
        low,
        high,
        color,
        glow: glow,
        paintIn: (room) => room == RoomId.yard ? color : null,
      );
    }

    part(
      -0.8,
      1.1,
      0.8,
      2.5,
      0.02,
      lit ? const Rgba(0.93, 0.84, 0.60) : const Rgba(0.20, 0.27, 0.28),
      lit ? 0.85 : 0.6,
    );
    for (final bar in const [-0.84, -0.04, 0.76]) {
      part(bar, 1.06, bar + 0.08, 2.54, 0.06, Finish.trim);
    }
    for (final rail in const [1.04, 2.46]) {
      part(-0.88, rail, 0.88, rail + 0.08, 0.08, Finish.trim);
    }
  }

  for (final (i, x) in const [-5.0, -2.4, 0.9, 3.4].indexed) {
    window(x, -6 - wallThickness / 2, Side.north, i.isOdd);
  }
  for (final (i, z) in const [-16.4, -14.2, -9.2, -7.4].indexed) {
    window(7 - wallThickness / 2, z, Side.west, i != 1);
  }
}

/// Three windows on the south side of the lab, with smoke outside.
void _buildLabWindows(MeshBaker mesh) {
  const z = 6 - wallThickness / 2;
  for (final x in const [9.4, 13.0, 16.6]) {
    void part(
      double left,
      double bottom,
      double right,
      double top,
      double out,
      Rgba color, [
      double glow = 0,
    ]) {
      mesh.block(
        Rect2(x + left, z - out, x + right, z),
        bottom,
        top,
        color,
        glow: glow,
      );
    }

    part(-1.35, 1.32, 1.35, 2.9, 0.03, const Rgba(0.40, 0.47, 0.46), 0.75);
    for (final bar in const [-1.35, -0.48, 0.42, 1.29]) {
      part(bar, 1.32, bar + 0.07, 2.9, 0.08, Finish.trim);
    }
    for (final rail in const [1.28, 2.22, 2.84]) {
      part(-1.38, rail, 1.38, rail + 0.07, 0.09, Finish.trim);
    }
  }
}

/// The main entrance, shut by the lockdown behind the evacuee's back.
void _buildShutter(MeshBaker mesh) {
  const z = 14 - wallThickness / 2;
  mesh.block(
    const Rect2(-1.7, z - 0.05, 1.7, z),
    0,
    2.6,
    const Rgba(0.42, 0.45, 0.44),
  );
  for (var y = 0.1; y < 2.5; y += 0.2) {
    mesh.block(
      Rect2(-1.6, z - 0.08, 1.6, z),
      y,
      y + 0.1,
      const Rgba(0.56, 0.59, 0.57),
    );
  }
  for (final x in const [-1.75, 1.65]) {
    mesh.block(Rect2(x, z - 0.12, x + 0.1, z), 0, 2.7, Finish.trim);
  }
  mesh.block(const Rect2(-1.75, z - 0.12, 1.75, z), 2.6, 2.75, Finish.trim);
}

/// Grass, paving, railings and the low walls.
void buildYard(MeshBaker mesh) {
  mesh.sheet(roomById(RoomId.yard).bounds, 0, Finish.grass);
  // Paving slabs, with grass showing between them.
  for (var x = -4.4; x < 6.8; x += 1.25) {
    mesh.block(
      Rect2(x, -13.2, x + 1.2, -10.8),
      0,
      0.03,
      const Rgba(0.68, 0.70, 0.64),
    );
  }
  for (final wall in yardWalls) {
    mesh
      ..block(wall, 0, yardWallHeight, Finish.facade)
      ..block(
        wall,
        yardWallHeight,
        yardWallHeight + 0.08,
        const Rgba(0.62, 0.66, 0.61),
        grow: 0.08,
      );
  }
  for (final fence in fences) {
    for (var z = fence.minZ + 0.06; z < fence.maxZ; z += 0.24) {
      mesh.block(
        Rect2(-0.02, z - 0.02, 0.02, z + 0.02),
        0,
        fenceHeight,
        Finish.trim,
      );
    }
    for (final y in const [0.25, 1.95]) {
      mesh.block(
        Rect2(-0.035, fence.minZ, 0.035, fence.maxZ),
        y,
        y + 0.07,
        Finish.trim,
      );
    }
    // Posts on either side of the gate.
    final end = fence.maxZ == -13 ? -13.0 : -11.0;
    mesh.block(
      Rect2(-0.09, end - 0.09, 0.09, end + 0.09),
      0,
      fenceHeight + 0.25,
      Finish.trim,
    );
  }
}

/// What can be seen over the yard's walls: trees and the rest of the campus.
void buildSurroundings(MeshBaker mesh) {
  const ground = Rgba(0.16, 0.25, 0.18);
  mesh
    ..block(const Rect2(-60, -70, 40, -18.15), -0.2, -0.05, ground)
    ..block(const Rect2(-60, -18.15, -7.15, 40), -0.2, -0.05, ground);
  void tree(double x, double z, double height) {
    mesh
      ..prism(
        vm.Vector3(x, 0, z),
        radius: 0.18,
        topRadius: 0.12,
        height: height * 0.4,
        sides: 6,
        color: const Rgba(0.30, 0.23, 0.17),
      )
      ..prism(
        vm.Vector3(x, height * 0.3, z),
        radius: height * 0.26,
        topRadius: 0,
        height: height * 0.45,
        sides: 7,
        color: const Rgba(0.17, 0.33, 0.21),
      )
      ..prism(
        vm.Vector3(x, height * 0.55, z),
        radius: height * 0.19,
        topRadius: 0,
        height: height * 0.45,
        sides: 7,
        color: const Rgba(0.21, 0.39, 0.25),
      );
  }

  for (final (x, z, height) in const [
    (-9.4, -7.5, 5.2),
    (-10.5, -12.2, 6.4),
    (-9.1, -16.4, 4.8),
    (-13.5, -9.6, 7.0),
    (-14.2, -15.6, 6.2),
    (-4.8, -20.6, 5.4),
    (0.6, -21.6, 6.6),
    (4.8, -20.4, 5.0),
    (-9.5, -21.5, 7.0),
    (-17.5, -12.4, 7.6),
  ]) {
    tree(x, z, height);
  }
  // Other buildings, with a few lights still on.
  for (final (area, height) in const [
    (Rect2(-34, -26, -24, -14), 9.0),
    (Rect2(-32, -10, -25, 2), 6.5),
    (Rect2(-16, -40, -2, -32), 8.0),
    (Rect2(4, -38, 16, -31), 11.0),
  ]) {
    mesh.block(area, 0, height, const Rgba(0.20, 0.27, 0.25));
    for (var y = 1.6; y < height - 1; y += 2.2) {
      for (var i = 0; i < 5; i++) {
        final on = (i * 7 + y * 3 + area.minX).round() % 4 == 0;
        final color = on
            ? const Rgba(0.95, 0.85, 0.58)
            : const Rgba(0.13, 0.18, 0.18);
        final x = area.minX + area.width * (i + 0.5) / 5;
        final z = area.minZ + area.depth * (i + 0.5) / 5;
        mesh
          ..block(
            Rect2(x - 0.5, area.maxZ, x + 0.5, area.maxZ + 0.05),
            y,
            y + 1.1,
            color,
            glow: on ? 0.9 : 0,
          )
          ..block(
            Rect2(area.maxX, z - 0.5, area.maxX + 0.05, z + 0.5),
            y,
            y + 1.1,
            color,
            glow: on ? 0.9 : 0,
          );
      }
    }
  }
}

/// Signs that never change, for each room.
Map<RoomId, SignMesh> buildSigns({required bool onWalls}) {
  final signs = {for (final room in rooms) room.id: SignMesh()};
  final foyer = signs[RoomId.foyer]!;
  final library = signs[RoomId.library]!;
  final lab = signs[RoomId.lab]!;
  final cafeteria = signs[RoomId.cafeteria]!;
  const face = wallThickness / 2 + 0.006;

  if (onWalls) {
    foyer.add(
      SignArt.crest,
      vm.Vector3(-2.35, 2.25, 6 + face),
      facing(Side.south),
      width: 1.15,
    );
    library.add(
      SignArt.libraryName,
      vm.Vector3(2.3, 2.55, -6 + face),
      facing(Side.south),
      width: 2.7,
    );
    lab.add(
      SignArt.labName,
      vm.Vector3(19 - face, 2.35, -1.95),
      facing(Side.west),
      width: 2.5,
    );
    cafeteria.add(
      SignArt.cafeteriaName,
      vm.Vector3(16.8, 2.4, -18 + face),
      facing(Side.south),
      width: 2.7,
    );
    return signs;
  }

  /// A two-sided sign under the ceiling that points to the way out.
  void hanging(SignMesh room, double x, double z, Side side, SignArt art) {
    final back = switch (art) {
      SignArt.exitLeft => SignArt.exitRight,
      SignArt.exitRight => SignArt.exitLeft,
      _ => null,
    };
    room.add(
      art,
      vm.Vector3(x, 2.8, z) + facing(side) * 0.045,
      facing(side),
      width: 1.05,
    );
    if (back == null) return;
    room.add(
      back,
      vm.Vector3(x, 2.8, z) - facing(side) * 0.045,
      facing(side) * -1.0,
      width: 1.05,
    );
  }

  for (final sign in hangingSigns) {
    hanging(signs[sign.room]!, sign.x, sign.z, sign.side, sign.art);
  }
  foyer
    ..add(
      SignArt.reception,
      vm.Vector3(-2.6, 0.62, 9.156),
      facing(Side.south),
      width: 1.1,
    )
    ..add(
      SignArt.lockdown,
      vm.Vector3(0, 3.02, 14 - face - 0.01),
      facing(Side.north),
      width: 1.7,
    );
  for (final x in [mailMonitors.first, mailMonitors.last]) {
    library.add(
      SignArt.idle,
      vm.Vector3(x, 1.16, mailScreenZ + 0.002),
      facing(Side.south),
      width: monitorWidth,
    );
  }
  lab
    ..add(
      SignArt.assembly,
      vm.Vector3(15.2, 1.95, -6 + face + 0.02),
      facing(Side.south),
      width: 0.72,
    )
    ..add(
      SignArt.server,
      vm.Vector3(18.09, 1.86, 0),
      facing(Side.west),
      width: 0.3,
    );
  for (final (i, computer) in devicesIn(RoomId.lab).indexed) {
    for (final side in const [Side.west, Side.east]) {
      lab.add(
        SignArt.computers[i],
        vm.Vector3(computer.x, 2.42, computer.z) + facing(side) * 0.03,
        facing(side),
        width: 0.53,
      );
    }
  }
  cafeteria
    ..add(
      SignArt.directory,
      vm.Vector3(12, 1.75, -18 + face + 0.05),
      facing(Side.south),
      width: 2.3,
    )
    ..add(
      SignArt.menu,
      vm.Vector3(17.54, 2.55, -10.9),
      facing(Side.west),
      width: 1.6,
    )
    ..add(
      SignArt.menu,
      vm.Vector3(17.54, 2.55, -14.1),
      facing(Side.west),
      width: 1.6,
    );
  for (final side in const [Side.east, Side.west]) {
    signs[RoomId.yard]!.add(
      SignArt.assembly,
      vm.Vector3(assemblySignX, 2.35, assemblyZ) + facing(side) * 0.045,
      facing(side),
      width: 1.2,
    );
  }
  return signs;
}

/// Where the sign at the assembly point stands, behind its circle.
const double assemblySignX = assemblyX - 1.9;

typedef HangingSign = ({
  RoomId room,
  double x,
  double z,
  Side side,
  SignArt art,
});

const List<HangingSign> hangingSigns = [
  (
    room: RoomId.foyer,
    x: 0,
    z: 8.7,
    side: Side.south,
    art: SignArt.exitAhead,
  ),
  (
    room: RoomId.library,
    x: 2.5,
    z: 0.6,
    side: Side.south,
    art: SignArt.exitRight,
  ),
  (
    room: RoomId.lab,
    x: 10.7,
    z: 0,
    side: Side.west,
    art: SignArt.exitLeft,
  ),
  (
    room: RoomId.cafeteria,
    x: 11.6,
    z: -9.6,
    side: Side.south,
    art: SignArt.exitLeft,
  ),
];

/// Pale tiles with thin joints, repeated over a floor or ceiling.
Texture2D tileTexture({required int across, required int down}) {
  const size = 128;
  final pixels = Uint8List(size * size * 4);
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final joint = x % (size ~/ across) < 2 || y % (size ~/ down) < 2;
      final shade = joint ? 206 : 255;
      pixels
        ..[(y * size + x) * 4] = shade
        ..[(y * size + x) * 4 + 1] = shade
        ..[(y * size + x) * 4 + 2] = shade
        ..[(y * size + x) * 4 + 3] = 255;
    }
  }
  return Texture2D.fromPixels(pixels, size, size);
}

/// The evening sky, paler towards the horizon.
Node buildSky() {
  const radius = 58.0;
  const sides = 20;
  const rings = [
    (-0.12, Rgba(0.52, 0.58, 0.54)),
    (0.10, Rgba(0.50, 0.60, 0.57)),
    (0.35, Rgba(0.26, 0.41, 0.42)),
    (0.80, Rgba(0.13, 0.24, 0.28)),
    (1.57, Rgba(0.09, 0.17, 0.21)),
  ];
  final positions = <double>[];
  final colors = <double>[];
  final indices = <int>[];
  for (final (height, color) in rings) {
    final paint = color.toLinearRgba();
    for (var i = 0; i < sides; i++) {
      final angle = i * 2 * math.pi / sides;
      positions.addAll([
        math.cos(height) * math.sin(angle) * radius,
        math.sin(height) * radius,
        math.cos(height) * math.cos(angle) * radius - 12,
      ]);
      colors.addAll([paint.x, paint.y, paint.z, 1]);
    }
  }
  for (var ring = 0; ring < rings.length - 1; ring++) {
    for (var i = 0; i < sides; i++) {
      final a = ring * sides + i;
      final b = ring * sides + (i + 1) % sides;
      // Wound to be seen from the inside.
      indices.addAll([a, b + sides, b, a, a + sides, b + sides]);
    }
  }
  return Node(
    mesh: Mesh(
      MeshGeometry.fromArrays(
        positions: Float32List.fromList(positions),
        colors: Float32List.fromList(colors),
        indices: indices,
        retainCpuData: false,
      ),
      UnlitMaterial(),
    ),
  );
}
