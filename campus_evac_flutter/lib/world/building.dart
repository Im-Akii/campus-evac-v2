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
  static const wood = Rgba(0.68, 0.54, 0.38);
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
    if (room.id.isOutdoors || room.id.isStairs) continue;
    floors.sheet(
      room.bounds,
      room.bottom,
      room.id == RoomId.gym ? Finish.wood : Finish.floor,
    );
  }
}

void buildCeilings(MeshBaker ceilings) {
  for (final room in rooms) {
    if (room.id.isOutdoors) continue;
    ceilings.sheet(room.bounds, room.top, Finish.ceiling, faceDown: true);
  }
}

/// The part of [area] inside [room], or null when it is all outside.
Rect2? _within(Rect2 area, Rect2 room, {double grow = 0}) {
  final part = Rect2(
    math.max(area.minX - grow, room.minX),
    math.max(area.minZ - grow, room.minZ),
    math.min(area.maxX + grow, room.maxX),
    math.min(area.maxZ + grow, room.maxZ),
  );
  return part.width > 0 && part.depth > 0 ? part : null;
}

/// The colour of the outer walls.
const Rgba brick = Rgba(0.60, 0.40, 0.33);

Rgba _wallIn(RoomId room) => room.isOutdoors ? brick : Finish.wall;

/// Rooms with a painted band along the walls, as in most schools.
bool _hasBand(RoomId room) =>
    room.isCorridor || room.isStairs || room == RoomId.lab;

/// Walls with their trims, door frames, lamps and windows.
void buildWalls(MeshBaker mesh) {
  bool wanted(RoomId room) => mesh.only?.contains(room) ?? true;

  for (final (floor, pieces) in walls.indexed) {
    final bottom = floor * storeyHeight;
    // The ground floor's walls reach up to the next floor, which shows in the
    // stairwells.
    final top = floor == 0 ? storeyHeight : bottom + wallHeight;
    for (final wall in pieces) {
      mesh.block(wall, bottom, top, Finish.wall, paintIn: _wallIn);
      for (final room in rooms) {
        if (!room.isOn(floor) || room.id.isOutdoors || !wanted(room.id)) {
          continue;
        }
        // On the stairs a level strip would cut through the steps.
        if (room.id.isStairs) continue;
        final trim = _within(wall, room.bounds, grow: 0.025);
        if (trim == null) continue;
        mesh.block(trim, bottom, bottom + 0.2, Finish.trim);
        if (!_hasBand(room.id)) continue;
        mesh.block(
          _within(wall, room.bounds, grow: 0.01)!,
          bottom + 0.2,
          bottom + 1.2,
          Finish.band,
        );
      }
    }
  }
  for (final wall in gymWalls) {
    mesh.block(wall, 0, gymHeight, Finish.wall, paintIn: _wallIn);
  }
  if (wanted(RoomId.gym)) _court(mesh);

  for (final door in doors) {
    if (door.kind == DoorKind.gate) continue;
    if (!wanted(door.from) && !wanted(door.to)) continue;
    _doorFrame(mesh, door);
  }

  for (final MapEntry(key: room, value: lights) in lamps.entries) {
    if (room.isOutdoors || !wanted(room)) continue;
    for (final lamp in lights) {
      mesh.box(
        lamp + vm.Vector3(0, 0.05, 0),
        vm.Vector3(panelWidth, 0.06, panelDepth),
        const Rgba(1, 0.99, 0.95),
        glow: 1.7,
      );
    }
  }

  for (final window in windows) {
    if (wanted(window.room)) _windowFrame(mesh, window);
  }
  // Flat pillars between the windows of the corridors.
  for (final room in rooms) {
    if (!room.id.isCorridor || !wanted(room.id)) continue;
    for (var x = -26.775; x < 28; x += 6.3) {
      if (x < room.bounds.minX + 0.5 || x > room.bounds.maxX - 0.5) continue;
      final area = Rect2(x - 0.2, 3.76, x + 0.2, 3.85);
      mesh
        ..block(area, room.bottom, room.top, Finish.wall)
        ..block(area, room.bottom, room.bottom + 0.3, Finish.trim, grow: 0.04);
    }
  }
}

/// What makes the gym a gym: the band along the walls, the lines on the floor
/// and the two baskets.
void _court(MeshBaker mesh) {
  final hall = roomById(RoomId.gym).bounds;
  for (final wall in gymWalls) {
    mesh
      ..block(_within(wall, hall, grow: 0.025)!, 0, 0.2, Finish.trim)
      ..block(_within(wall, hall, grow: 0.01)!, 0.2, 1.8, Finish.band);
  }
  const line = Rgba(0.94, 0.94, 0.90);
  const court = Rect2(-34, 13, -18, 27);
  void paint(double minX, double minZ, double maxX, double maxZ) =>
      mesh.block(Rect2(minX, minZ, maxX, maxZ), 0, 0.008, line);
  paint(court.minX, court.minZ, court.maxX, court.minZ + 0.08);
  paint(court.minX, court.maxZ - 0.08, court.maxX, court.maxZ);
  paint(court.minX, court.minZ, court.minX + 0.08, court.maxZ);
  paint(court.maxX - 0.08, court.minZ, court.maxX, court.maxZ);
  paint(court.minX, 19.96, -27, 20.04);
  paint(-25, 19.96, court.maxX, 20.04);
  for (final side in const [-1.0, 1.0]) {
    final wall = side < 0 ? hall.minZ + 0.15 : hall.maxZ - 0.15;
    final out = -side;
    final x = hall.centerX;
    // The key in front of the basket.
    paint(x - 1.8, wall + out * 4, x + 1.8, wall + out * 4 + 0.08);
    void part(
      double wide,
      double near,
      double far,
      double low,
      double high,
      Rgba color,
    ) {
      final a = wall + out * near;
      final b = wall + out * far;
      mesh.block(
        Rect2(x - wide / 2, math.min(a, b), x + wide / 2, math.max(a, b)),
        low,
        high,
        color,
      );
    }

    part(0.14, 0, 0.9, 3.3, 3.44, Finish.steel);
    part(1.8, 0.9, 0.96, 2.9, 4, line);
    part(0.6, 0.955, 0.965, 3.05, 3.5, Finish.red);
    // The ring, as a square seen from the side.
    part(0.46, 1.0, 1.04, 3.02, 3.06, Finish.red);
    part(0.46, 1.42, 1.46, 3.02, 3.06, Finish.red);
    for (final edge in const [-0.23, 0.19]) {
      final a = wall + out * 1.0;
      final b = wall + out * 1.46;
      mesh.block(
        Rect2(x + edge, math.min(a, b), x + edge + 0.04, math.max(a, b)),
        3.02,
        3.06,
        Finish.red,
      );
    }
  }
}

void _doorFrame(MeshBaker mesh, Door door) {
  final bottom = door.bottom;
  mesh.block(
    door.bounds,
    bottom + doorHeight,
    door.id == DoorId.gym
        ? gymHeight
        : bottom + (door.floor == 0 ? storeyHeight : wallHeight),
    Finish.wall,
    paintIn: _wallIn,
  );
  const post = 0.1;
  const reveal = wallThickness / 2 + 0.05;
  Rect2 part(double from, double to) => door.alongX
      ? Rect2(door.x + from, door.z - reveal, door.x + to, door.z + reveal)
      : Rect2(door.x - reveal, door.z + from, door.x + reveal, door.z + to);
  for (final side in const [-1, 1]) {
    final at = side * (doorWidth / 2 + post / 2 - 0.03);
    mesh.block(
      part(at - post / 2, at + post / 2),
      bottom,
      bottom + doorHeight + post,
      Finish.trim,
    );
  }
  mesh.block(
    part(-doorWidth / 2, doorWidth / 2),
    bottom + doorHeight - 0.02,
    bottom + doorHeight + post,
    Finish.trim,
  );
}

/// A window on the inside of an outer wall. [side] is the way it faces.
typedef IndoorWindow = ({RoomId room, double x, double z, Side side});

const double windowWidth = 1.9;
const double windowHeight = 1.5;
const double _sill = 1.3;

final List<IndoorWindow> windows = [
  for (final (room, places) in const <(RoomId, List<double>)>[
    (RoomId.library, [-21.6, -17.4, -10.2]),
    (RoomId.lab, [-6.9, -1, 5.0]),
    (RoomId.cafeteria, [8.6, 17.2, 20.2]),
    (RoomId.staffRoom, [-21.8, -14.2]),
    (RoomId.broadcast, [4.2]),
  ])
    for (final x in places)
      (room: room, x: x, z: -10 + wallThickness / 2, side: Side.south),
  for (final room in rooms)
    if (room.id.isCorridor)
      for (var i = 0; i < 19; i++)
        if (-28.35 + i * 3.15 case final x
            when x > room.bounds.minX + 1.2 && x < room.bounds.maxX - 1.2)
          (room: room.id, x: x, z: 4 - wallThickness / 2, side: Side.north),
];

double _middleOf(IndoorWindow window) =>
    roomById(window.room).bottom + _sill + windowHeight / 2;

/// The frame. What can be seen through it is one of the signs.
void _windowFrame(MeshBaker mesh, IndoorWindow window) {
  final out = window.side == Side.south ? 1.0 : -1.0;
  final middle = _middleOf(window);
  void part(double left, double low, double right, double high, double deep) {
    mesh.block(
      Rect2(
        window.x + left,
        math.min(window.z, window.z + out * deep),
        window.x + right,
        math.max(window.z, window.z + out * deep),
      ),
      middle + low,
      middle + high,
      Finish.top,
    );
  }

  const w = windowWidth / 2;
  const h = windowHeight / 2;
  part(-w - 0.07, -h - 0.07, -w, h + 0.07, 0.07);
  part(w, -h - 0.07, w + 0.07, h + 0.07, 0.07);
  part(-0.03, -h, 0.03, h, 0.05);
  part(-w, h, w, h + 0.07, 0.07);
  part(-w, 0.28, w, 0.33, 0.05);
  part(-w - 0.12, -h - 0.09, w + 0.12, -h, 0.16);
}

/// The ground of the courtyard and its low walls.
void buildYard(MeshBaker mesh) {
  final area = roomById(RoomId.yard).bounds;
  mesh.sheet(area, 0, const Rgba(0.34, 0.45, 0.32));
  const slab = Rgba(0.66, 0.66, 0.60);
  for (var z = area.minZ + 0.15; z < area.maxZ - 0.5; z += 1.32) {
    for (final x in const [-1.98, -0.66, 0.66]) {
      mesh.block(Rect2(x, z, x + 1.28, z + 1.28), 0, 0.03, slab);
    }
  }
  // A square around the assembly point.
  for (var x = -4.62; x < 4.6; x += 1.32) {
    for (var z = 20.9; z < 27; z += 1.32) {
      if (x > -2.1 && x < 1.9) continue;
      mesh.block(Rect2(x, z, x + 1.28, z + 1.28), 0, 0.03, slab);
    }
  }
  for (final wall in yardWalls) {
    mesh
      ..block(wall, 0, yardWallHeight, brick)
      ..block(
        wall,
        yardWallHeight,
        yardWallHeight + 0.09,
        const Rgba(0.66, 0.66, 0.60),
        grow: 0.08,
      );
  }
}

/// Signs that never change, for each room.
Map<RoomId, SignMesh> buildSigns({required bool onWalls}) {
  final signs = {for (final room in rooms) room.id: SignMesh()};
  final hall = signs[RoomId.foyer]!;
  final library = signs[RoomId.library]!;
  final lab = signs[RoomId.lab]!;
  final cafeteria = signs[RoomId.cafeteria]!;
  const face = wallThickness / 2 + 0.006;

  if (onWalls) {
    hall.add(
      SignArt.crest,
      vm.Vector3(-3.6, 2.2, face),
      facing(Side.south),
      width: 1.3,
    );
    library.add(
      SignArt.libraryName,
      vm.Vector3(-13.8, 2.6, -10 + face),
      facing(Side.south),
      width: 2.5,
    );
    lab.add(
      SignArt.labName,
      vm.Vector3(6 - face, 2.55, -2.4),
      facing(Side.west),
      width: 2.4,
    );
    cafeteria.add(
      SignArt.cafeteriaName,
      vm.Vector3(6 + face, 2.45, -3),
      facing(Side.east),
      width: 2.5,
    );
    signs[RoomId.gym]!.add(
      SignArt.gymName,
      vm.Vector3(-36 + face, 3.6, 20),
      facing(Side.east),
      width: 5,
    );
    for (final (room, side) in const [
      (RoomId.westStairs, -1.0),
      (RoomId.eastStairs, 1.0),
    ]) {
      signs[room]!
        ..add(
          SignArt.toFirst,
          vm.Vector3(side * 28.5, 3.4, -10 + face),
          facing(Side.south),
          width: 1.7,
        )
        ..add(
          SignArt.toGround,
          vm.Vector3(side * 25.5, 4.4, -10 + face),
          facing(Side.south),
          width: 1.7,
        );
    }
    return signs;
  }

  for (final window in windows) {
    signs[window.room]!.add(
      SignArt.view,
      vm.Vector3(
        window.x,
        _middleOf(window),
        window.z + (window.side == Side.south ? 0.008 : -0.008),
      ),
      facing(window.side),
      width: windowWidth,
    );
  }

  for (final sign in hangingSigns) {
    signs[sign.room]!.add(
      sign.art,
      vm.Vector3(sign.x, roomById(sign.room).bottom + 2.95, sign.z) +
          facing(sign.side) * 0.045,
      facing(sign.side),
      width: 1.05,
    );
    // The back tells where you are.
    signs[sign.room]!.add(
      SignArt.nameOf(sign.room),
      vm.Vector3(sign.x, roomById(sign.room).bottom + 2.95, sign.z) -
          facing(sign.side) * 0.045,
      facing(sign.side) * -1.0,
      width: 1.02,
    );
  }
  hall
    ..add(
      SignArt.reception,
      vm.Vector3(-2.6, 0.62, 9.156),
      facing(Side.south),
      width: 1.1,
    )
    ..add(
      SignArt.lockdown,
      vm.Vector3(-3.4, 2.1, 14 - face - 0.01),
      facing(Side.north),
      width: 1.9,
    );
  lab.add(
    SignArt.server,
    vm.Vector3(5.09, 1.86, cableTrunkZ),
    facing(Side.west),
    width: 0.3,
  );
  for (final (i, computer) in devicesFor(RoomId.lab).indexed) {
    for (final side in const [Side.south, Side.north]) {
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
      vm.Vector3(14, 1.75, -10 + face + 0.05),
      facing(Side.south),
      width: 2.3,
    )
    ..add(
      SignArt.menu,
      vm.Vector3(22.34, 2.55, -3.6),
      facing(Side.west),
      width: 1.6,
    )
    ..add(
      SignArt.menu,
      vm.Vector3(22.34, 2.55, -6.6),
      facing(Side.west),
      width: 1.6,
    );
  final up = storeyHeight;
  signs[RoomId.staffRoom]!.add(
    SignArt.duty,
    vm.Vector3(-18, up + 1.75, -10 + face + 0.05),
    facing(Side.south),
    width: 2.3,
  );
  signs[RoomId.serverRoom]!.add(
    SignArt.drives,
    vm.Vector3(19, up + 1.36, -9.44),
    facing(Side.south),
    width: 2.5,
  );
  for (final (room, x) in const [
    (RoomId.classroomA, -7.5),
    (RoomId.classroomB, 10.0),
  ]) {
    signs[room]!.add(
      SignArt.blackboard,
      vm.Vector3(x, up + 1.75, -10 + face + 0.03),
      facing(Side.south),
      width: 4.2,
    );
  }
  // Over the main gate, for whoever runs towards it.
  signs[RoomId.field]!.add(
    SignArt.schoolName,
    vm.Vector3(0, 3.3, 73.84),
    facing(Side.north),
    width: 3.6,
  );
  signs[RoomId.yard]!.add(
    SignArt.schoolName,
    vm.Vector3(0, 4.75, 14 + face + 0.004),
    facing(Side.south),
    width: 6.4,
  );
  return signs;
}

typedef HangingSign = ({
  RoomId room,
  double x,
  double z,
  Side side,
  SignArt art,
});

/// Signs under the ceiling that point to the way out.
const List<HangingSign> hangingSigns = [
  (room: RoomId.foyer, x: 0, z: 6.6, side: Side.north, art: SignArt.exitAhead),
  (
    room: RoomId.westCorridor,
    x: -11.8,
    z: 2.2,
    side: Side.west,
    art: SignArt.exitAhead,
  ),
  (
    room: RoomId.eastCorridor,
    x: 11.8,
    z: 2.2,
    side: Side.east,
    art: SignArt.exitAhead,
  ),
  (
    room: RoomId.upperHall,
    x: 0,
    z: 2.2,
    side: Side.north,
    art: SignArt.exitAhead,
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
  const radius = 125.0;
  const sides = 24;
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
        math.cos(height) * math.cos(angle) * radius + 35,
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
