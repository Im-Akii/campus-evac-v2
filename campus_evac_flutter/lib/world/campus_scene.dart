import 'dart:math' as math;

import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../ui/material.dart' show Color, Colors, Size;
import '../ui/theme.dart';
import 'baked_mesh.dart';
import 'sign_texture.dart';

const double _eyeHeight = 1.62;

/// Draws the campus from the shared layout. It only reads game state and never
/// decides anything, so it can be swapped for a 2D view.
class CampusScene {
  CampusScene() {
    scene.exposure = 1.2;
    // Frame time follows the number of pixels, so the engine may lower the
    // resolution when frames run late. Edge smoothing stays on: without it, or
    // below this scale, edges turn into visible steps.
    scene.renderQuality
      ..adaptive = true
      ..targetFrameRate = 60
      ..minRenderScale = 0.6
      ..adaptiveTiers = false;
    scene.fog
      ..enabled = true
      ..mode = FogMode.exponential
      ..setColor(const Rgba(0.16, 0.17, 0.17))
      ..density = 0.015;
    _buildRooms();
    _buildWalls();
    _buildDoors();
    _buildFurniture();
    _buildAssemblyPoint();
    _letterSigns();
  }

  final Scene scene = Scene();

  /// Shows the light stored in the meshes.
  final UnlitMaterial _baked = UnlitMaterial();

  final Map<DoorId, _DoorNodes> _doors = {};
  final Map<RoomId, UnlitMaterial> _screens = {};
  final Node _assembly = Node();
  final UnlitMaterial _assemblySign = UnlitMaterial()
    ..baseColorFactor = _linear(Sign.green);
  double _smoke = 0;
  double _time = 0;

  /// Loads and compiles everything the 3D view needs, so the game does not
  /// open on a loading screen with the clock running.
  Future<void> prepare() async {
    try {
      final start = cameraFor(
        x: spawnX,
        z: spawnZ,
        yaw: 0,
        pitch: 0,
        walked: 0,
      );
      await scene.warmUp([RenderView(camera: start)], includeOffscreen: true);
    } catch (_) {
      // The 3D view loads again when it opens, and offers a retry if it fails.
    }
  }

  /// Starts large and high-density screens at a pixel count that ordinary
  /// laptops can draw, instead of leaving the engine to find it frame by frame.
  void fitTo(Size pixels) {
    const enough = 1600 * 1000;
    final count = math.max(1.0, pixels.width * pixels.height);
    scene.renderScale = math.min(1, math.sqrt(enough / count));
  }

  /// Brings the picture up to date with the game.
  void update(
    double seconds, {
    required Set<DoorId> openDoors,
    required double smoke,
    required RoomId? puzzleRoom,
    required bool alarm,
  }) {
    _time += seconds;
    // The lights beat red when time is nearly up.
    final beat = alarm ? 0.5 + 0.5 * math.sin(_time * 5) : 0.0;
    _baked.baseColorFactor = vm.Vector4(1, 1 - beat * 0.6, 1 - beat * 0.65, 1);
    final ease = 1 - math.exp(-seconds * 3);
    _smoke += (smoke - _smoke) * ease;
    scene.fog.density = 0.015 + _smoke * _smoke * 0.42;
    for (final MapEntry(key: id, value: door) in _doors.entries) {
      door.update(open: openDoors.contains(id), ease: ease);
    }
    final pulse = 0.85 + 0.15 * math.sin(_time * 3);
    for (final MapEntry(key: room, value: screen) in _screens.entries) {
      final light = room == puzzleRoom ? pulse : 0.04;
      screen.baseColorFactor = vm.Vector4(light, light, light, 1);
    }
    _assembly.visible = openDoors.contains(DoorId.cafeteriaYard);
  }

  PerspectiveCamera cameraFor({
    required double x,
    required double z,
    required double yaw,
    required double pitch,
    required double walked,
  }) {
    final eye = vm.Vector3(
      x,
      _eyeHeight + math.sin(walked * 3.6) * 0.03,
      z,
    );
    final flat = math.cos(pitch);
    return PerspectiveCamera(
      fovRadiansY: 66 * math.pi / 180,
      position: eye,
      target:
          eye +
          vm.Vector3(
            math.sin(yaw) * flat,
            math.sin(pitch),
            -math.cos(yaw) * flat,
          ),
      fovFar: 90,
    );
  }

  void _buildRooms() {
    const floors = {
      RoomId.foyer: Rgba(0.60, 0.62, 0.58),
      RoomId.library: Rgba(0.56, 0.45, 0.35),
      RoomId.lab: Rgba(0.45, 0.53, 0.58),
      RoomId.cafeteria: Rgba(0.68, 0.62, 0.52),
      RoomId.yard: Rgba(0.44, 0.64, 0.42),
    };
    for (final room in rooms) {
      final bounds = room.bounds;
      final x = bounds.centerX;
      final z = bounds.centerZ;
      final mesh = BakedMesh()
        ..box(
          vm.Vector3(x, -0.1, z),
          vm.Vector3(bounds.width, 0.2, bounds.depth),
          floors[room.id]!,
        );
      if (room.id != RoomId.yard) {
        mesh
          ..box(
            vm.Vector3(x, wallHeight + 0.1, z),
            vm.Vector3(bounds.width, 0.2, bounds.depth),
            const Rgba(0.78, 0.79, 0.76),
          )
          ..box(
            vm.Vector3(x, wallHeight - 0.04, z),
            vm.Vector3(1.8, 0.08, 0.4),
            lampColors[room.id]!,
            glow: 2.4,
          );
      }
      scene.add(mesh.build(_baked));
    }
  }

  void _buildWalls() {
    const paint = Rgba(0.80, 0.81, 0.76);
    const band = Rgba(0.33, 0.50, 0.44);
    final mesh = BakedMesh();
    for (final wall in walls) {
      mesh
        ..box(
          vm.Vector3(wall.centerX, wallHeight / 2, wall.centerZ),
          vm.Vector3(wall.width, wallHeight, wall.depth),
          paint,
        )
        ..box(
          vm.Vector3(wall.centerX, 0.5, wall.centerZ),
          vm.Vector3(wall.width + 0.02, 1.0, wall.depth + 0.02),
          band,
        )
        // Escape routes are marked low down, where smoke is thinnest.
        ..box(
          vm.Vector3(wall.centerX, 0.34, wall.centerZ),
          vm.Vector3(wall.width + 0.04, 0.07, wall.depth + 0.04),
          const Rgba(0.72, 0.95, 0.66),
          glow: 0.9,
        );
    }
    // The piece of wall above each doorway.
    for (final door in doors) {
      mesh.box(
        vm.Vector3(door.x, (doorHeight + wallHeight) / 2, door.z),
        vm.Vector3(
          door.bounds.width,
          wallHeight - doorHeight,
          door.bounds.depth,
        ),
        paint,
      );
    }
    scene.add(mesh.build(_baked));
  }

  void _buildDoors() {
    for (final door in doors) {
      final center = vm.Vector3(door.x, doorHeight / 2, door.z);
      vm.Vector3 across(double wide, double high, double thick) => door.alongX
          ? vm.Vector3(wide, high, thick)
          : vm.Vector3(thick, high, wide);
      final panel =
          (BakedMesh(center)
                ..box(
                  center,
                  across(doorWidth - 0.02, doorHeight, 0.12),
                  const Rgba(0.42, 0.48, 0.47),
                )
                ..box(
                  center - vm.Vector3(0, 0.2, 0),
                  across(doorWidth * 0.7, 0.1, 0.24),
                  const Rgba(0.75, 0.77, 0.76),
                ))
              .build(_baked);
      scene.add(panel);
      final sign = UnlitMaterial();
      _addBoard(
        vm.Vector3(door.x, doorHeight + 0.32, door.z),
        across(0.9, 0.3, wallThickness + 0.12),
        sign,
      );
      _doors[door.id] = _DoorNodes(panel, sign);
    }
  }

  void _buildFurniture() {
    const wood = Rgba(0.60, 0.43, 0.30);
    const steel = Rgba(0.48, 0.51, 0.52);
    const top = Rgba(0.80, 0.76, 0.67);
    final mesh = BakedMesh();
    for (final item in furniture) {
      final bounds = item.bounds;
      final x = bounds.centerX;
      final z = bounds.centerZ;
      switch (item.kind) {
        case FurnitureKind.shelf:
          _buildShelf(mesh, item, wood);
        case FurnitureKind.table || FurnitureKind.desk:
          mesh.box(
            vm.Vector3(x, item.height - 0.03, z),
            vm.Vector3(bounds.width, 0.06, bounds.depth),
            top,
          );
          for (final cornerX in [bounds.minX + 0.08, bounds.maxX - 0.08]) {
            for (final cornerZ in [bounds.minZ + 0.08, bounds.maxZ - 0.08]) {
              mesh.box(
                vm.Vector3(cornerX, (item.height - 0.06) / 2, cornerZ),
                vm.Vector3(0.07, item.height - 0.06, 0.07),
                steel,
              );
            }
          }
          if (item.kind == FurnitureKind.desk) {
            mesh
              ..box(
                vm.Vector3(x, item.height + 0.27, z),
                vm.Vector3(0.72, 0.44, 0.05),
                const Rgba(0.13, 0.15, 0.17),
              )
              ..box(
                vm.Vector3(x, item.height + 0.025, z),
                vm.Vector3(0.24, 0.05, 0.2),
                steel,
              );
          }
        case FurnitureKind.counter:
          mesh
            ..box(
              vm.Vector3(x, item.height / 2, z),
              vm.Vector3(bounds.width - 0.1, item.height, bounds.depth - 0.1),
              wood,
            )
            ..box(
              vm.Vector3(x, item.height + 0.03, z),
              vm.Vector3(bounds.width, 0.06, bounds.depth),
              top,
            );
        case FurnitureKind.planter:
          mesh.box(
            vm.Vector3(x, item.height * 0.3, z),
            vm.Vector3(bounds.width, item.height * 0.6, bounds.depth),
            steel,
          );
          // A clipped hedge, in three uneven blocks.
          for (final (i, high) in const [0.62, 0.78, 0.55].indexed) {
            mesh.box(
              vm.Vector3(
                x + (i - 1) * bounds.width * 0.3,
                item.height * 0.6 + high / 2,
                z,
              ),
              vm.Vector3(bounds.width * 0.3, high, bounds.depth * 0.8),
              const Rgba(0.30, 0.52, 0.30),
            );
          }
        case FurnitureKind.terminal:
          mesh.box(
            vm.Vector3(x, item.height / 2, z),
            vm.Vector3(bounds.width, item.height, bounds.depth),
            steel,
          );
          _buildScreen(item);
      }
    }
    scene.add(mesh.build(_baked));
  }

  void _buildShelf(BakedMesh mesh, Furniture item, Rgba wood) {
    const levels = 4;
    const colors = [
      Rgba(0.68, 0.24, 0.20),
      Rgba(0.22, 0.42, 0.56),
      Rgba(0.25, 0.50, 0.37),
      Rgba(0.80, 0.64, 0.30),
      Rgba(0.48, 0.32, 0.48),
      Rgba(0.84, 0.80, 0.70),
    ];
    final bounds = item.bounds;
    final z = bounds.centerZ;
    final gap = item.height / levels;
    final random = math.Random((bounds.minZ * 10).round());
    for (final x in [bounds.minX + 0.03, bounds.maxX - 0.03]) {
      mesh.box(
        vm.Vector3(x, item.height / 2, z),
        vm.Vector3(0.06, item.height, bounds.depth),
        wood,
      );
    }
    for (var level = 0; level < levels; level++) {
      final y = level * gap + 0.03;
      mesh.box(
        vm.Vector3(bounds.centerX, y, z),
        vm.Vector3(bounds.width - 0.12, 0.06, bounds.depth),
        wood,
      );
      for (var x = bounds.minX + 0.14; x < bounds.maxX - 0.14; x += 0.1) {
        if (random.nextDouble() < 0.16) continue;
        final high = 0.30 + random.nextDouble() * 0.12;
        mesh.box(
          vm.Vector3(x, y + 0.03 + high / 2, z),
          vm.Vector3(0.09, high, bounds.depth * 0.8),
          colors[random.nextInt(colors.length)],
        );
      }
    }
  }

  /// A console screen, which lights up while its puzzle is waiting.
  void _buildScreen(Furniture item) {
    final bounds = item.bounds;
    final x = bounds.centerX;
    final z = bounds.centerZ;
    final screen = UnlitMaterial();
    _addBoard(
      vm.Vector3(x, item.height + 0.5, z),
      bounds.width > bounds.depth
          ? vm.Vector3(1.6, 0.9, 0.08)
          : vm.Vector3(0.08, 0.9, 1.6),
      screen,
    );
    _screens[roomAt(x, z)!] = screen;
  }

  void _buildAssemblyPoint() {
    final glow = UnlitMaterial()
      ..baseColorFactor = vm.Vector4(0.0, 0.85, 0.42, 1);
    _assembly
      ..visible = false
      ..add(
        Node(
          mesh: Mesh(
            CylinderGeometry(
              bottomRadius: assemblyRadius,
              topRadius: assemblyRadius,
              height: 0.06,
            ),
            glow,
          ),
        )..position = vm.Vector3(assemblyX, 0.03, assemblyZ),
      )
      ..add(
        Node(
          mesh: Mesh(CuboidGeometry(vm.Vector3(0.12, 2.9, 0.12)), glow),
        )..position = vm.Vector3(assemblyX, 1.45, assemblyZ - 1.2),
      );
    // Broadside to the cafeteria door, where the evacuee comes out.
    _faces(
      vm.Vector3(assemblyX, 3.4, assemblyZ - 1.2),
      vm.Vector3(0.08, 1.0, 2.0),
      _assemblySign,
    ).forEach(_assembly.add);
    scene.add(_assembly);
  }

  /// Lettering needs the font, so the boards are plain colours until then.
  Future<void> _letterSigns() async {
    Future<Texture2D> board(
      String heading,
      double aspect, {
      String? detail,
      Color color = Sign.green,
      Color ink = Colors.white,
    }) => paintSign(
      heading,
      detail: detail,
      aspect: aspect,
      board: color,
      ink: ink,
    );
    const screens = {
      RoomId.library: 'Library inbox',
      RoomId.lab: 'Computer lab',
      RoomId.cafeteria: 'Badge control',
    };
    final exit = await board('Exit', 3);
    final locked = await board('Locked', 3, color: Sign.red);
    for (final door in _doors.values) {
      door.letter(exit: exit, locked: locked);
    }
    _assemblySign
      ..baseColorTexture = await board('Assembly\npoint', 2)
      ..baseColorFactor = vm.Vector4(1, 1, 1, 1);
    for (final MapEntry(key: room, value: screen) in _screens.entries) {
      screen.baseColorTexture = await board(
        screens[room]!,
        1.6 / 0.9,
        detail: 'Press E to look closer',
        color: Sign.glow,
        ink: Sign.ink,
      );
    }
  }

  static vm.Vector4 _linear(Color color) =>
      Rgba(color.r, color.g, color.b).toLinearRgba();

  /// A solid board with [lettering] on its two broad sides.
  void _addBoard(
    vm.Vector3 center,
    vm.Vector3 size,
    UnlitMaterial lettering,
  ) {
    final body = BakedMesh()..box(center, size, const Rgba(0.20, 0.24, 0.23));
    scene.add(body.build(_baked));
    _faces(center, size, lettering).forEach(scene.add);
  }

  /// Two thin sheets on the broad sides of a board. A single box would repeat
  /// the lettering, squashed, along its edges.
  static List<Node> _faces(
    vm.Vector3 center,
    vm.Vector3 size,
    UnlitMaterial lettering,
  ) {
    const sheet = 0.004;
    final facesX = size.x < size.z;
    final out = facesX
        ? vm.Vector3(size.x / 2 + sheet / 2, 0, 0)
        : vm.Vector3(0, 0, size.z / 2 + sheet / 2);
    final shape = facesX
        ? vm.Vector3(sheet, size.y, size.z)
        : vm.Vector3(size.x, size.y, sheet);
    return [
      for (final side in [out, -out])
        Node(mesh: Mesh(CuboidGeometry(shape), lettering))
          ..position = center + side,
    ];
  }
}

class _DoorNodes {
  _DoorNodes(this.panel, this.sign);
  final Node panel;
  final UnlitMaterial sign;
  Texture2D? _exit;
  Texture2D? _locked;
  double _lift = 0;

  void letter({required Texture2D exit, required Texture2D locked}) {
    _exit = exit;
    _locked = locked;
  }

  /// Open doors slide up into the wall.
  void update({required bool open, required double ease}) {
    _lift += ((open ? doorHeight - 0.05 : 0) - _lift) * ease;
    final at = panel.position;
    panel.position = vm.Vector3(at.x, doorHeight / 2 + _lift, at.z);
    panel.visible = _lift < doorHeight - 0.15;
    sign
      ..baseColorTexture = open ? _exit : _locked
      ..baseColorFactor = _exit != null
          ? vm.Vector4(1, 1, 1, 1)
          : CampusScene._linear(open ? Sign.green : Sign.red);
  }
}
