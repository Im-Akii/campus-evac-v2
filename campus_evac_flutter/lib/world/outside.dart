import 'dart:math' as math;

import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'baked_mesh.dart';
import 'building.dart';

const _pane = Rgba(0.17, 0.23, 0.25);
const _litPane = Rgba(0.96, 0.85, 0.58);
const _stone = Rgba(0.68, 0.67, 0.60);

/// Everything that can only be seen from outdoors: the front of the school, the
/// grounds and what lies around them. It is one shape with plain light, so the
/// whole view costs a single step to draw.
void buildOutside(MeshBaker mesh) {
  _school(mesh);
  _gym(mesh);
  _grounds(mesh);
  _town(mesh);
}

void _school(MeshBaker mesh) {
  const south = 4 + wallThickness / 2;
  const front = 14 + wallThickness / 2;
  const top = storeyHeight * 2;

  // The wings. The main hall stands between them, so the ground floor has a
  // gap there.
  for (final (from, to) in const [(-30.15, -6.15), (6.15, 30.15)]) {
    mesh
      ..block(Rect2(from, south - 0.1, to, south), 0, storeyHeight, brick)
      ..block(Rect2(from, south, to, south + 0.05), 0, 0.5, _stone);
  }
  mesh
    ..block(
      const Rect2(-30.15, south - 0.1, 30.15, south),
      storeyHeight,
      top,
      brick,
    )
    ..block(
      const Rect2(-30.2, south - 0.1, 30.2, south + 0.08),
      storeyHeight - 0.12,
      storeyHeight + 0.12,
      _stone,
    )
    ..block(
      const Rect2(-30.4, -10.4, 30.4, south + 0.25),
      top,
      top + 0.35,
      _stone,
    )
    ..block(const Rect2(-30.15, -10.15, -30.05, south), 0, top, brick)
    ..block(const Rect2(30.05, -10.15, 30.15, south), 0, top, brick);

  // The sides and the roof of the main hall, and the raised front with the
  // name of the school.
  for (final x in const [-6.2, 6.15]) {
    mesh.block(Rect2(x, south, x + 0.05, front), 0, storeyHeight, brick);
  }
  mesh
    ..block(
      const Rect2(-6.3, south, 6.3, front - 0.2),
      storeyHeight,
      storeyHeight + 0.25,
      _stone,
    )
    ..block(
      const Rect2(-6.2, front - 0.35, 6.2, front),
      wallHeight + 0.4,
      5.5,
      brick,
    )
    ..block(
      const Rect2(-6.3, front - 0.45, 6.3, front + 0.08),
      5.5,
      5.72,
      _stone,
    )
    // The canopy over the doors.
    ..block(
      const Rect2(-2.4, front, 2.4, front + 1.5),
      2.95,
      3.12,
      _stone,
    );
  for (final x in const [-2.2, 2.1]) {
    mesh.block(
      Rect2(x, front + 1.3, x + 0.1, front + 1.4),
      0,
      2.95,
      Finish.trim,
    );
  }

  void window(double x, double z, double bottom, {required bool lit}) {
    mesh
      ..block(
        Rect2(x - 0.95, z, x + 0.95, z + 0.05),
        bottom - 0.08,
        bottom + 1.68,
        _stone,
      )
      ..block(
        Rect2(x - 0.85, z, x + 0.85, z + 0.07),
        bottom,
        bottom + 1.6,
        lit ? _litPane : _pane,
        glow: lit ? 0.9 : 0.7,
      )
      ..block(
        Rect2(x - 0.03, z, x + 0.03, z + 0.09),
        bottom,
        bottom + 1.6,
        _stone,
      )
      ..block(
        Rect2(x - 0.85, z, x + 0.85, z + 0.09),
        bottom + 0.98,
        bottom + 1.04,
        _stone,
      );
  }

  for (var i = 0; i < 19; i++) {
    final x = -28.35 + i * 3.15;
    if (x.abs() > 7.4) window(x, south, 1.15, lit: i * 5 % 7 < 3);
    window(x, south, storeyHeight + 1.15, lit: i * 3 % 8 < 3);
  }
  for (final x in const [-4.3, 4.3]) {
    window(x, front, 1.15, lit: true);
  }
}

void _gym(MeshBaker mesh) {
  const height = gymHeight + 0.5;
  const area = Rect2(-36.2, 9.8, -15.8, 30.2);
  // The wall with the door in it belongs to the courtyard.
  mesh
    ..block(Rect2(area.minX, area.minZ, area.maxX, 9.9), 0, height, brick)
    ..block(Rect2(area.minX, 30.1, area.maxX, area.maxZ), 0, height, brick)
    ..block(
      Rect2(area.minX, area.minZ, area.minX + 0.1, area.maxZ),
      0,
      height,
      brick,
    )
    ..block(area, height, height + 0.3, _stone, grow: 0.3);
  for (var x = -34.0; x < -17; x += 3.2) {
    mesh.block(
      Rect2(x, 30.2, x + 2.2, 30.25),
      4.2,
      5.4,
      _litPane,
      glow: 0.8,
    );
  }
}

/// The sports field with its lines, goals, stand and floodlights, the path and
/// the railings.
void _grounds(MeshBaker mesh) {
  const lawn = Rgba(0.30, 0.42, 0.29);
  const pitch = Rgba(0.33, 0.50, 0.31);
  const stripe = Rgba(0.36, 0.54, 0.33);
  const line = Rgba(0.86, 0.90, 0.84);
  const track = Rgba(0.56, 0.32, 0.25);
  mesh
    // The courtyard has a ground of its own, with real light.
    ..block(const Rect2(-90, -40, 90, 4), -0.3, -0.06, lawn)
    ..block(const Rect2(-90, 4, -16, 30), -0.3, -0.06, lawn)
    ..block(const Rect2(16, 4, 90, 30), -0.3, -0.06, lawn)
    ..block(const Rect2(-16, 4, 16, 14), -0.3, -0.06, lawn)
    ..block(const Rect2(-90, 30, 90, 150), -0.3, -0.03, lawn)
    ..block(const Rect2(-31, 34, 31, 72), -0.03, 0, track);
  for (var i = 0; i < 9; i++) {
    final x = -27.0 + i * 6;
    mesh.block(
      Rect2(x, 38, x + 6, 68),
      0,
      0.02,
      i.isEven ? pitch : stripe,
    );
  }
  void paint(Rect2 area) => mesh.block(area, 0.02, 0.03, line);
  paint(const Rect2(-25.1, 39.9, 25.1, 40.05));
  paint(const Rect2(-25.1, 65.95, 25.1, 66.1));
  paint(const Rect2(-25.1, 39.9, -24.95, 66.1));
  paint(const Rect2(24.95, 39.9, 25.1, 66.1));
  paint(const Rect2(-0.08, 40, 0.08, 66));
  for (var i = 0; i < 28; i++) {
    final angle = i * 2 * math.pi / 28;
    final x = math.sin(angle) * 4.2;
    final z = 53 + math.cos(angle) * 4.2;
    paint(Rect2(x - 0.35, z - 0.35, x + 0.35, z + 0.35));
  }
  for (final side in const [-1.0, 1.0]) {
    final goal = side * 25;
    for (final z in const [50.2, 55.8]) {
      mesh.block(
        Rect2(goal - 0.06, z - 0.06, goal + 0.06, z + 0.06),
        0,
        2.3,
        line,
      );
    }
    mesh.block(Rect2(goal - 0.06, 50.2, goal + 0.06, 55.8), 2.2, 2.32, line);
    // Floodlights in the corners.
    for (final z in const [36.0, 70.0]) {
      final x = side * 29;
      mesh
        ..block(
          Rect2(x - 0.12, z - 0.12, x + 0.12, z + 0.12),
          0,
          9,
          Finish.steel,
        )
        ..block(
          Rect2(x - 1.1, z - 0.15, x + 1.1, z + 0.15),
          9,
          9.9,
          Finish.dark,
        )
        ..block(
          Rect2(x - 0.95, z - 0.2, x + 0.95, z + 0.2),
          9.15,
          9.75,
          const Rgba(1, 0.98, 0.88),
          glow: 1.4,
        );
    }
  }
  // The stand along the far side.
  for (var step = 0; step < 4; step++) {
    mesh.block(
      Rect2(32, 42, 35.4 - step * 0.8, 64),
      step * 0.42,
      (step + 1) * 0.42,
      step.isEven ? _stone : Finish.steel,
    );
  }

  for (final fence in fences) {
    final along = fence.width > fence.depth;
    final length = along ? fence.width : fence.depth;
    // Far railings need fewer bars to look right.
    final gap = fence.minZ < 31 ? 0.3 : 1.2;
    for (var at = 0.1; at < length; at += gap) {
      final x = along ? fence.minX + at : fence.centerX;
      final z = along ? fence.centerZ : fence.minZ + at;
      mesh.block(
        Rect2(x - 0.02, z - 0.02, x + 0.02, z + 0.02),
        0,
        fenceHeight,
        Finish.trim,
      );
    }
    for (final y in const [0.25, 1.95]) {
      mesh.block(
        along
            ? Rect2(
                fence.minX,
                fence.centerZ - 0.035,
                fence.maxX,
                fence.centerZ + 0.035,
              )
            : Rect2(
                fence.centerX - 0.035,
                fence.minZ,
                fence.centerX + 0.035,
                fence.maxZ,
              ),
        y,
        y + 0.07,
        Finish.trim,
      );
    }
  }
  // Behind the main gate: paving, the pavement and the street.
  mesh
    ..block(const Rect2(-8, 74, 8, 84), 0, 0.02, const Rgba(0.52, 0.52, 0.48))
    ..block(const Rect2(-90, 84, 90, 87), 0, 0.05, const Rgba(0.46, 0.46, 0.43))
    ..block(const Rect2(-90, 87, 90, 95), 0, 0.02, const Rgba(0.17, 0.18, 0.19))
    // The path from gate to gate.
    ..block(
      const Rect2(-1.4, 30, 1.4, 38),
      0,
      0.012,
      const Rgba(0.5, 0.5, 0.45),
    )
    ..block(
      const Rect2(-1.4, 68, 1.4, 74),
      0,
      0.012,
      const Rgba(0.5, 0.5, 0.45),
    )
    // The arch with the name of the school.
    ..block(const Rect2(-2, 73.86, 2, 74.14), 2.95, 3.68, brick)
    ..block(const Rect2(-2.1, 73.8, 2.1, 74.2), 3.68, 3.8, _stone);
  for (final x in const [-1.85, 1.75]) {
    mesh.block(Rect2(x, 73.95, x + 0.1, 74.05), 0, 2.95, Finish.trim);
  }
  for (final door in doors) {
    if (door.kind != DoorKind.gate) continue;
    for (final side in const [-1.12, 1.12]) {
      final x = door.x + side;
      mesh
        ..block(
          Rect2(x - 0.2, door.z - 0.2, x + 0.2, door.z + 0.2),
          0,
          2.6,
          brick,
        )
        ..block(
          Rect2(x - 0.26, door.z - 0.26, x + 0.26, door.z + 0.26),
          2.6,
          2.75,
          _stone,
        );
    }
  }
}

/// Trees and houses around the school, with a few lights still on.
void _town(MeshBaker mesh) {
  final random = math.Random(11);
  for (var i = 0; i < 46; i++) {
    // All the way round, but not where the gates and the building are.
    final angle = i * 2 * math.pi / 46;
    final x = math.sin(angle) * (46 + random.nextDouble() * 14);
    final z = 40 + math.cos(angle) * (54 + random.nextDouble() * 14);
    if (x.abs() < 12 && z > 60) continue;
    if (x.abs() < 38 && z > -14 && z < 76) continue;
    tree(mesh, x, z, 6 + random.nextDouble() * 4);
  }
  for (final (x, z, height) in const [
    (-20.0, 7.2, 5.0),
    (-12.4, 8.6, 6.0),
    (12.8, 8.2, 5.8),
    (20.5, 7.4, 6.4),
    (27.4, 12.6, 6.8),
    (22.6, 19.4, 7.2),
    (28.2, 26.0, 6.2),
  ]) {
    tree(mesh, x, z, height);
  }
  for (final (area, height) in const [
    (Rect2(-78, 24, -64, 40), 11.0),
    (Rect2(-80, 56, -66, 70), 8.0),
    (Rect2(62, 18, 74, 34), 9.0),
    (Rect2(64, 52, 78, 64), 12.0),
    (Rect2(-40, 112, -24, 122), 9.0),
    (Rect2(20, 110, 38, 122), 11.0),
  ]) {
    mesh.block(area, 0, height, const Rgba(0.22, 0.27, 0.27));
    final toSchool = area.centerX.sign;
    for (var y = 1.6; y < height - 1; y += 2.2) {
      for (var i = 0; i < 5; i++) {
        final on = (i * 7 + y * 3 + area.minX).round() % 4 == 0;
        final color = on ? _litPane : const Rgba(0.13, 0.18, 0.18);
        final z = area.minZ + area.depth * (i + 0.5) / 5;
        final x = area.minX + area.width * (i + 0.5) / 5;
        final wall = toSchool < 0 ? area.maxX : area.minX;
        mesh
          ..block(
            Rect2(wall - 0.05, z - 0.6, wall + 0.05, z + 0.6),
            y,
            y + 1.2,
            color,
            glow: on ? 0.9 : 0,
          )
          ..block(
            Rect2(x - 0.6, area.minZ - 0.05, x + 0.6, area.minZ),
            y,
            y + 1.2,
            color,
            glow: on ? 0.9 : 0,
          );
      }
    }
  }
}

void tree(MeshBaker mesh, double x, double z, double height) {
  mesh
    ..prism(
      vm.Vector3(x, 0, z),
      radius: 0.2,
      topRadius: 0.13,
      height: height * 0.42,
      sides: 6,
      color: const Rgba(0.30, 0.23, 0.17),
    )
    ..prism(
      vm.Vector3(x, height * 0.36, z),
      radius: height * 0.15,
      topRadius: height * 0.27,
      height: height * 0.2,
      sides: 7,
      color: const Rgba(0.18, 0.33, 0.20),
    )
    ..prism(
      vm.Vector3(x, height * 0.56, z),
      radius: height * 0.27,
      topRadius: height * 0.12,
      height: height * 0.34,
      sides: 7,
      color: const Rgba(0.23, 0.41, 0.25),
    );
}
