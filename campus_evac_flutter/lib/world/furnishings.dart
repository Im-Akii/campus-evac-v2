import 'dart:math' as math;

import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'baked_mesh.dart';
import 'building.dart';
import 'outside.dart';
import 'signs.dart';

/// How high the middle of a monitor on a desk is.
const double monitorHeight = 1.13;
const double monitorWidth = 0.72;

/// The monitors on the library's long desk. The middle one is in use.
const List<double> mailMonitors = [-15.0, -13.8, -12.6];
const double mailScreenZ = -9.47;

/// Where the lab's network cable runs along the ceiling.
const double cableTrunkZ = -5.8;

/// Everything in the rooms that stays where it is.
void furnish(MeshBaker mesh) {
  for (final item in furniture) {
    mesh.lift = item.floor * storeyHeight;
    final area = item.bounds;
    final room = roomAt(area.centerX, area.centerZ, item.floor);
    if (!(mesh.only?.contains(room) ?? true)) continue;
    switch (item.kind) {
      case FurnitureKind.shelf:
        _shelf(mesh, item);
      case FurnitureKind.desk:
        _table(mesh, item);
        _computer(mesh, area);
      case FurnitureKind.mailDesk:
        _mailDesk(mesh, item);
      case FurnitureKind.table:
        _table(mesh, item);
      case FurnitureKind.chair:
        _chair(mesh, item);
      case FurnitureKind.counter:
        _servery(mesh, item);
      case FurnitureKind.reception:
        _reception(mesh, item);
      case FurnitureKind.bench:
        _bench(mesh, item);
      case FurnitureKind.lockers:
        _lockers(mesh, item);
      case FurnitureKind.tree:
        tree(mesh, area.centerX, area.centerZ, item.height);
      case FurnitureKind.planter:
        _planter(mesh, item);
      case FurnitureKind.kiosk:
        _kiosk(mesh, item);
      case FurnitureKind.serverRack:
        _rack(mesh, item);
      case FurnitureKind.driveRack:
        mesh
          ..block(area, 0.45, 2.15, Finish.dark)
          ..block(area, 2.15, 2.2, Finish.steel, grow: 0.04);
      case FurnitureKind.console:
        _console(mesh, item);
      case FurnitureKind.scannerDesk:
        _table(mesh, item);
        _monitor(mesh, -26.03, area.centerZ, item.height, Side.east);
        _keyboard(mesh, -26.03, area.centerZ, item.height, Side.east);
        // The aerials of the scanner.
        for (final z in const [-0.62, 0.62]) {
          mesh
            ..box(
              vm.Vector3(-26.2, item.height + 0.05, area.centerZ + z),
              vm.Vector3(0.24, 0.1, 0.24),
              Finish.dark,
            )
            ..prism(
              vm.Vector3(-26.2, item.height + 0.1, area.centerZ + z),
              radius: 0.02,
              height: 0.7,
              sides: 5,
              color: Finish.steel,
            );
        }
      case FurnitureKind.panelPost:
        mesh
          ..box(
            vm.Vector3(area.centerX, 0.55, area.centerZ),
            vm.Vector3(0.12, 1.1, 0.12),
            Finish.trim,
          )
          ..box(
            vm.Vector3(area.centerX, 1.35, area.centerZ - 0.02),
            vm.Vector3(0.48, 0.58, 0.2),
            Finish.trim,
          );
    }
  }
  mesh.lift = 0;
  _wallFittings(mesh);
}

void _table(MeshBaker mesh, Furniture item) {
  final area = item.bounds;
  mesh.block(area, item.height - 0.05, item.height, Finish.top);
  for (final x in [area.minX + 0.08, area.maxX - 0.08]) {
    for (final z in [area.minZ + 0.08, area.maxZ - 0.08]) {
      mesh.box(
        vm.Vector3(x, (item.height - 0.05) / 2, z),
        vm.Vector3(0.07, item.height - 0.05, 0.07),
        Finish.dark,
      );
    }
  }
}

/// A monitor's casing and stand. [side] is the way the screen faces.
void _monitor(MeshBaker mesh, double x, double z, double desk, Side side) {
  final along = side == Side.north || side == Side.south;
  vm.Vector3 size(double wide, double high, double deep) =>
      along ? vm.Vector3(wide, high, deep) : vm.Vector3(deep, high, wide);
  mesh
    ..box(
      vm.Vector3(x, desk + (monitorHeight - 0.75), z),
      size(monitorWidth + 0.06, monitorWidth / 1.6 + 0.06, 0.05),
      Finish.dark,
    )
    ..box(
      vm.Vector3(x, desk + 0.09, z) - facing(side) * 0.03,
      size(0.08, 0.18, 0.04),
      Finish.dark,
    )
    ..box(vm.Vector3(x, desk + 0.012, z), size(0.3, 0.024, 0.2), Finish.dark);
}

/// A keyboard and mouse in front of a screen that faces [side].
void _keyboard(MeshBaker mesh, double x, double z, double desk, Side side) {
  final along = side == Side.north || side == Side.south;
  final front = facing(side) * 0.27;
  final right = vm.Vector3(0, 1, 0).cross(facing(side)) * 0.32;
  mesh
    ..box(
      vm.Vector3(x, desk + 0.012, z) + front,
      along ? vm.Vector3(0.44, 0.024, 0.15) : vm.Vector3(0.15, 0.024, 0.44),
      Finish.dark,
    )
    ..box(
      vm.Vector3(x, desk + 0.014, z) + front + right,
      along ? vm.Vector3(0.06, 0.028, 0.1) : vm.Vector3(0.1, 0.028, 0.06),
      Finish.dark,
    );
}

/// One of the lab's numbered computers. Its plate hangs above it.
void _computer(MeshBaker mesh, Rect2 desk) {
  const top = 0.75;
  final x = desk.centerX;
  final z = desk.centerZ - 0.05;
  _monitor(mesh, x, z, top, Side.south);
  _keyboard(mesh, x, z, top, Side.south);
  // The tower stands on the side nearer to the middle of the room.
  final tower = x + (x < -1 ? 0.62 : -0.62);
  mesh
    ..box(
      vm.Vector3(tower, top + 0.22, z - 0.05),
      vm.Vector3(0.2, 0.44, 0.44),
      Finish.dark,
    )
    ..box(
      vm.Vector3(tower, top + 0.33, z + 0.175),
      vm.Vector3(0.12, 0.025, 0.01),
      const Rgba(0.45, 0.95, 0.65),
      glow: 0.9,
    )
    ..box(
      vm.Vector3(x, 2.42, z),
      vm.Vector3(0.58, 0.38, 0.05),
      Finish.trim,
    );
}

void _mailDesk(MeshBaker mesh, Furniture item) {
  final area = item.bounds;
  mesh.block(area, item.height - 0.05, item.height, Finish.top);
  for (final x in [area.minX, area.centerX - 0.03, area.maxX - 0.06]) {
    mesh.block(
      Rect2(x, area.minZ + 0.05, x + 0.06, area.maxZ - 0.05),
      0,
      item.height - 0.05,
      Finish.trim,
    );
  }
  mesh.block(
    Rect2(area.minX, area.minZ + 0.05, area.maxX, area.minZ + 0.09),
    0.25,
    item.height - 0.05,
    Finish.trim,
  );
  for (final x in mailMonitors) {
    _monitor(mesh, x, mailScreenZ - 0.03, item.height, Side.south);
    _keyboard(mesh, x, mailScreenZ - 0.03, item.height, Side.south);
  }
}

void _chair(MeshBaker mesh, Furniture item) {
  final area = item.bounds;
  mesh.block(area, 0.42, 0.48, Finish.chair);
  for (final x in [area.minX + 0.03, area.maxX - 0.03]) {
    for (final z in [area.minZ + 0.03, area.maxZ - 0.03]) {
      mesh.box(
        vm.Vector3(x, 0.21, z),
        vm.Vector3(0.04, 0.42, 0.04),
        Finish.dark,
      );
    }
  }
  final out = facing(item.back) * (area.width / 2 - 0.025);
  final along = item.back == Side.north || item.back == Side.south;
  mesh.box(
    vm.Vector3(area.centerX, 0.72, area.centerZ) + out,
    along
        ? vm.Vector3(area.width, 0.42, 0.05)
        : vm.Vector3(0.05, 0.42, area.depth),
    Finish.chair,
  );
}

void _shelf(MeshBaker mesh, Furniture item) {
  const levels = 4;
  const books = [
    Rgba(0.62, 0.54, 0.40),
    Rgba(0.80, 0.73, 0.58),
    Rgba(0.33, 0.38, 0.39),
    Rgba(0.50, 0.30, 0.24),
    Rgba(0.24, 0.42, 0.36),
    Rgba(0.76, 0.62, 0.30),
  ];
  final area = item.bounds;
  final gap = (item.height - 0.08) / levels;
  final random = math.Random((area.minZ * 10).round());
  for (final x in [area.minX, area.maxX - 0.06]) {
    mesh.block(
      Rect2(x, area.minZ, x + 0.06, area.maxZ),
      0,
      item.height,
      Finish.band,
    );
  }
  for (var level = 0; level <= levels; level++) {
    final y = level * gap;
    mesh.block(
      Rect2(area.minX + 0.06, area.minZ, area.maxX - 0.06, area.maxZ),
      y,
      y + 0.06,
      Finish.band,
    );
    if (level == levels) break;
    var x = area.minX + 0.1;
    while (x < area.maxX - 0.24) {
      final wide = 0.07 + random.nextDouble() * 0.08;
      if (random.nextDouble() > 0.1) {
        mesh.block(
          Rect2(x, area.minZ + 0.06, x + wide - 0.012, area.maxZ - 0.06),
          y + 0.06,
          y + 0.32 + random.nextDouble() * 0.13,
          books[random.nextInt(books.length)],
        );
      }
      x += wide;
    }
  }
}

void _reception(MeshBaker mesh, Furniture item) {
  final area = item.bounds;
  mesh
    ..block(area, 0, item.height - 0.08, Finish.top, grow: -0.12)
    ..block(area, 0, 0.12, Finish.trim, grow: -0.08)
    ..block(area, item.height - 0.08, item.height, Finish.trim)
    // The receptionist's monitor, seen from behind.
    ..box(
      vm.Vector3(-3.05, item.height + 0.34, 8.55),
      vm.Vector3(0.7, 0.44, 0.05),
      Finish.dark,
    )
    ..box(
      vm.Vector3(-3.05, item.height + 0.08, 8.58),
      vm.Vector3(0.1, 0.16, 0.05),
      Finish.dark,
    )
    ..box(
      vm.Vector3(-3.05, item.height + 0.012, 8.55),
      vm.Vector3(0.32, 0.024, 0.2),
      Finish.dark,
    )
    // A tray for the emergency card.
    ..box(
      vm.Vector3(-2, item.height + 0.01, 9),
      vm.Vector3(0.56, 0.02, 0.34),
      Finish.dark,
    )
    ..box(
      vm.Vector3(-3.45, item.height + 0.09, 9.0),
      vm.Vector3(0.24, 0.18, 0.2),
      Finish.steel,
    );
}

/// The cafeteria's serving counter with its hood.
void _servery(MeshBaker mesh, Furniture item) {
  final area = item.bounds;
  final x = area.minX;
  mesh
    ..block(area, 0, 0.12, Finish.dark, grow: -0.1)
    ..block(area, 0.12, item.height - 0.06, Finish.band, grow: -0.06)
    ..block(area, item.height - 0.06, item.height, Finish.top)
    ..block(
      Rect2(x + 0.15, area.minZ, x + 1.44, area.maxZ),
      2.3,
      2.8,
      Finish.trim,
    )
    ..block(
      Rect2(x + 0.3, area.minZ + 0.2, x + 1.1, area.maxZ - 0.2),
      2.27,
      2.3,
      const Rgba(1, 0.93, 0.78),
      glow: 1.3,
    );
  for (var z = area.minZ + 0.9; z < area.maxZ - 0.5; z += 1.45) {
    mesh
      ..block(
        Rect2(x + 0.35, z, x + 0.85, z + 0.9),
        item.height,
        item.height + 0.08,
        Finish.steel,
      )
      ..block(
        Rect2(x + 0.4, z + 0.05, x + 0.8, z + 0.42),
        item.height + 0.08,
        item.height + 0.15,
        const Rgba(0.80, 0.55, 0.30),
      )
      ..block(
        Rect2(x + 0.4, z + 0.48, x + 0.8, z + 0.85),
        item.height + 0.08,
        item.height + 0.16,
        const Rgba(0.48, 0.62, 0.30),
      );
  }
  // A stack of trays at the end.
  for (var i = 0; i < 5; i++) {
    mesh.block(
      Rect2(x + 0.2, area.maxZ - 0.55, x + 0.65, area.maxZ - 0.2),
      item.height + i * 0.03,
      item.height + i * 0.03 + 0.02,
      Finish.chair,
    );
  }
}

void _planter(MeshBaker mesh, Furniture item) {
  final area = item.bounds;
  final x = area.centerX;
  final z = area.centerZ;
  mesh
    ..block(area, 0, item.height * 0.75, const Rgba(0.62, 0.62, 0.57))
    ..block(
      area,
      item.height * 0.75,
      item.height * 0.78,
      const Rgba(0.26, 0.20, 0.15),
      grow: -0.1,
    )
    ..prism(
      vm.Vector3(x, item.height * 0.7, z),
      radius: 0.05,
      height: 0.5,
      sides: 6,
      color: const Rgba(0.38, 0.28, 0.19),
    );
  final wide = area.width * 0.95;
  for (final (dx, y, dz, size) in const [
    (0.0, 1.15, 0.0, 0.8),
    (0.2, 1.42, 0.12, 0.5),
    (-0.2, 1.5, -0.1, 0.45),
    (0.0, 1.72, 0.05, 0.42),
  ]) {
    mesh.box(
      vm.Vector3(x + dx * wide, y, z + dz * wide),
      vm.Vector3(wide * size, 0.42 * (0.6 + size / 2), wide * size),
      Finish.leaves,
    );
  }
}

/// The badge terminal's stand. Its screen leans back a little.
void _kiosk(MeshBaker mesh, Furniture item) {
  final area = item.bounds;
  mesh
    ..block(area, 0, 0.1, Finish.dark)
    ..block(area, 0.1, item.height, Finish.steel, grow: -0.14)
    ..block(
      Rect2(
        area.minX + 0.03,
        area.minZ + 0.1,
        area.minX + 0.25,
        area.maxZ - 0.1,
      ),
      item.height,
      1.86,
      Finish.dark,
    )
    ..block(
      Rect2(
        area.minX + 0.04,
        area.minZ + 0.18,
        area.minX + 0.265,
        area.maxZ - 0.18,
      ),
      1.78,
      1.82,
      const Rgba(0.45, 0.95, 0.65),
      glow: 1,
    );
}

/// A desk full of sliders, with a screen in the middle and two loudspeakers.
void _console(MeshBaker mesh, Furniture item) {
  final area = item.bounds;
  final top = item.height;
  mesh
    ..block(area, 0, top - 0.08, Finish.trim, grow: -0.08)
    ..block(area, top - 0.08, top, Finish.dark);
  for (var i = 0; i < 16; i++) {
    final x = area.minX + 0.18 + i * 0.16;
    final z = area.maxZ - 0.22 - (i * 5 % 7) * 0.02;
    mesh
      ..block(
        Rect2(x, area.maxZ - 0.36, x + 0.02, area.maxZ - 0.08),
        top,
        top + 0.004,
        Finish.steel,
      )
      ..block(
        Rect2(x - 0.03, z, x + 0.05, z + 0.04),
        top,
        top + 0.03,
        i % 4 == 0 ? Finish.red : Finish.top,
      );
  }
  for (final x in [area.minX + 0.1, area.maxX - 0.4]) {
    mesh
      ..block(
        Rect2(x, area.minZ + 0.05, x + 0.3, area.minZ + 0.35),
        top,
        top + 0.5,
        Finish.dark,
      )
      ..block(
        Rect2(x + 0.06, area.minZ + 0.35, x + 0.24, area.minZ + 0.36),
        top + 0.08,
        top + 0.28,
        Finish.steel,
      );
  }
  _monitor(mesh, 0.6, area.minZ + 0.45, top, Side.south);
}

void _bench(MeshBaker mesh, Furniture item) {
  final area = item.bounds;
  mesh.block(
    area,
    item.height - 0.07,
    item.height,
    const Rgba(0.62, 0.45, 0.28),
  );
  for (final z in [area.minZ + 0.2, area.maxZ - 0.28]) {
    mesh.block(
      Rect2(area.minX + 0.05, z, area.maxX - 0.05, z + 0.08),
      0,
      item.height - 0.07,
      Finish.dark,
    );
  }
}

/// A row of lockers against the wall behind it.
void _lockers(MeshBaker mesh, Furniture item) {
  const wide = 0.42;
  const paints = [Rgba(0.24, 0.46, 0.42), Rgba(0.27, 0.51, 0.46)];
  final area = item.bounds;
  const bottom = 0.0;
  final top = item.height;
  final front = area.maxZ;
  mesh
    ..block(area, bottom, top, Finish.dark, grow: -0.03)
    ..block(area, top, top + 0.03, Finish.trim);
  final count = (area.width / wide).floor();
  final start = area.centerX - count * wide / 2;
  for (var i = 0; i < count; i++) {
    final x = start + i * wide;
    mesh
      ..block(
        Rect2(x + 0.012, front - 0.02, x + wide - 0.012, front),
        bottom + 0.1,
        top - 0.02,
        paints[i % 5 == 2 ? 1 : 0],
      )
      ..block(
        Rect2(x + 0.31, front, x + 0.345, front + 0.02),
        bottom + 0.95,
        bottom + 1.1,
        Finish.steel,
      )
      ..block(
        Rect2(x + 0.1, front, x + 0.3, front + 0.004),
        bottom + 1.55,
        bottom + 1.66,
        Finish.dark,
      );
  }
}

void _rack(MeshBaker mesh, Furniture item) {
  final area = item.bounds;
  mesh.block(area, 0, item.height, Finish.dark);
  for (var i = 0; i < 7; i++) {
    final y = 0.25 + i * 0.2;
    mesh.block(
      Rect2(area.minX - 0.015, area.minZ + 0.06, area.minX, area.maxZ - 0.06),
      y,
      y + 0.15,
      const Rgba(0.24, 0.28, 0.27),
    );
    for (var light = 0; light < 3; light++) {
      final z = area.minZ + 0.14 + light * 0.09;
      mesh.block(
        Rect2(area.minX - 0.022, z, area.minX, z + 0.04),
        y + 0.06,
        y + 0.09,
        const Rgba(0.45, 0.95, 0.65),
        glow: (i + light) % 3 == 0 ? 0.35 : 1,
      );
    }
  }
}

/// Hanging signs, noticeboards and fire extinguishers.
void _wallFittings(MeshBaker mesh) {
  for (final sign in hangingSigns) {
    final along = sign.side == Side.north || sign.side == Side.south;
    vm.Vector3 size(double wide, double high, double deep) =>
        along ? vm.Vector3(wide, high, deep) : vm.Vector3(deep, high, wide);
    if (!(mesh.only?.contains(sign.room) ?? true)) continue;
    final up = roomById(sign.room).bottom;
    mesh.box(
      vm.Vector3(sign.x, up + 2.95, sign.z),
      size(1.11, 1.05 / SignArt.exitAhead.aspect + 0.06, 0.08),
      Finish.trim,
    );
    for (final side in const [-0.4, 0.4]) {
      mesh.box(
        vm.Vector3(sign.x, up + 3.28, sign.z) +
            (along ? vm.Vector3(side, 0, 0) : vm.Vector3(0, 0, side)),
        vm.Vector3(0.03, 0.26, 0.03),
        Finish.dark,
      );
    }
  }

  // The noticeboard in the main hall.
  const east = 6 - wallThickness / 2;
  mesh
    ..block(const Rect2(east - 0.05, 8.2, east, 10), 1.25, 2.35, Finish.trim)
    ..block(
      const Rect2(east - 0.06, 8.27, east, 9.93),
      1.32,
      2.28,
      const Rgba(0.70, 0.56, 0.38),
    );
  for (final (z, y, wide, high, color) in const [
    (8.45, 1.75, 0.3, 0.4, Rgba(0.93, 0.92, 0.86)),
    (8.9, 1.5, 0.28, 0.36, Rgba(0.70, 0.84, 0.74)),
    (9.3, 1.8, 0.34, 0.3, Rgba(0.93, 0.92, 0.86)),
    (8.88, 1.98, 0.24, 0.2, Rgba(0.92, 0.80, 0.48)),
    (9.38, 1.42, 0.3, 0.28, Rgba(0.93, 0.92, 0.86)),
  ]) {
    mesh.block(Rect2(east - 0.066, z, east, z + wide), y, y + high, color);
  }

  // The card reader next to the first door, and the release of the front doors.
  mesh
    ..box(
      vm.Vector3(-6 + wallThickness / 2 + 0.035, 1.3, 3.7),
      vm.Vector3(0.07, 0.47, 0.33),
      Finish.dark,
    )
    ..box(
      vm.Vector3(2, 1.35, 14 - wallThickness / 2 - 0.035),
      vm.Vector3(0.46, 0.58, 0.07),
      Finish.dark,
    );

  // The board in the staff room and the blackboards.
  for (final (room, x, wide, high) in const [
    (RoomId.staffRoom, -18.0, 2.42, 1.72),
    (RoomId.classroomA, -7.5, 4.3, 1.58),
    (RoomId.classroomB, 10.0, 4.3, 1.58),
  ]) {
    if (!(mesh.only?.contains(room) ?? true)) continue;
    mesh.box(
      vm.Vector3(x, storeyHeight + 1.75, -10 + wallThickness / 2 + 0.018),
      vm.Vector3(wide, high, 0.036),
      Finish.steel,
    );
  }

  // The directory's frame.
  mesh.box(
    vm.Vector3(14, 1.75, -10 + wallThickness / 2 + 0.025),
    vm.Vector3(2.42, 2.3 / SignArt.directory.aspect + 0.12, 0.05),
    Finish.steel,
  );

  void extinguisher(double x, double z) {
    mesh
      ..box(vm.Vector3(x, 0.98, z), vm.Vector3(0.34, 0.66, 0.02), Finish.steel)
      ..prism(
        vm.Vector3(x, 0.72, z + 0.1),
        radius: 0.08,
        height: 0.4,
        color: Finish.red,
      )
      ..prism(
        vm.Vector3(x, 1.12, z + 0.1),
        radius: 0.06,
        topRadius: 0.03,
        height: 0.06,
        color: Finish.red,
      )
      ..box(
        vm.Vector3(x + 0.02, 1.2, z + 0.1),
        vm.Vector3(0.12, 0.04, 0.04),
        Finish.dark,
      );
  }

  for (final x in const [1.7, -17.55, 13.45]) {
    extinguisher(x, wallThickness / 2 + 0.01);
  }
}
