import 'dart:math' as math;

import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../game/read_view.dart';
import '../ui/material.dart' show Size;
import 'baked_mesh.dart';
import 'building.dart';
import 'fixtures.dart';
import 'furnishings.dart';
import 'signs.dart';

const double _eyeHeight = 1.62;

/// How fast the warden's camera picture refreshes, like a real one.
const double cameraFrameRate = 12;

/// Draws the campus from the shared layout. It only reads game state and never
/// decides anything, so it can be swapped for a 2D view.
class CampusScene {
  CampusScene() {
    scene.exposure = 1.08;
    // Frame time follows the number of pixels, so the engine may change the
    // resolution, but not turn off the smoothing of edges.
    scene.renderQuality
      ..adaptive = true
      ..adaptiveTiers = false;
    scene.fog
      ..enabled = true
      ..mode = FogMode.exponential
      ..setColor(smokeColor)
      ..density = _clearAir;
    for (final room in _rooms.values) {
      scene.add(room.node);
    }
    _build();
    _signs.paint();
  }

  static const _clearAir = 0.006;

  final Scene scene = Scene();
  final SignSheet _signs = SignSheet();
  final Map<RoomId, _RoomNodes> _rooms = {
    for (final room in RoomId.values) room: _RoomNodes(),
  };
  late final List<DoorFixture> _doors;
  late final List<HazeFixture> _haze;
  late final Map<RoomId, SmokeFixture> _smokeLayers;
  late final Map<String, ScreenFixture> _computers;
  late final Map<String, CableFixture> _cables;
  late final ScreenFixture _mail;
  late final ScreenFixture _reader;
  late final ScreenFixture _gate;
  late final Map<String, Node> _marks;
  final CardFixture _card = CardFixture();
  final AssemblyFixture _assembly = AssemblyFixture();
  final PersonFixture _person = PersonFixture();
  double _smoke = 0;
  double _time = 0;

  /// Loads and compiles everything the 3D view needs, so the game does not
  /// open on a loading screen.
  Future<void> prepare() async {
    try {
      final start = eyeCamera(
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

  /// Gets ready for the evacuee's view on a screen with this many [pixels].
  /// It starts with as many as an ordinary laptop draws in time. From there the
  /// engine sharpens the picture while frames are on time, and gives up some
  /// sharpness when they run late.
  void showWalk(Size pixels) {
    final count = math.max(1.0, pixels.width * pixels.height);
    double scaleFor(double drawn) => math.min(1, math.sqrt(drawn / count));
    final start = scaleFor(700e3);
    scene.renderScale = start;
    scene.renderQuality
      ..targetFrameRate = 60
      ..minRenderScale = scaleFor(380e3) / start
      ..maxRenderScale = scaleFor(1800e3) / start;
  }

  /// Gets ready for the warden's small camera picture, which is slow on
  /// purpose. The engine must not take that for a struggling computer.
  void showCamera() {
    scene.renderScale = 1;
    scene.renderQuality
      ..targetFrameRate = cameraFrameRate
      ..minRenderScale = 0.6
      ..maxRenderScale = 1;
  }

  /// Brings the campus up to date with the game, for somebody looking from
  /// [room]. Only a security camera sees the evacuee.
  void update(
    double seconds,
    GameView view, {
    required RoomId room,
    required bool throughCamera,
  }) {
    _time += seconds;
    final open = view.doors;
    for (final door in _doors) {
      door.update(seconds, open: open.contains(door.door.id));
    }

    // Rooms behind a closed door cannot be seen. They form a line, so this
    // looks along it in both directions.
    final visible = {room};
    for (var i = room.index; i < RoomId.yard.index; i++) {
      if (!_doors[i].isAjar) break;
      visible.add(RoomId.values[i + 1]);
    }
    for (var i = room.index - 1; i >= 0; i--) {
      if (!_doors[i].isAjar) break;
      visible.add(RoomId.values[i]);
    }
    for (final door in _doors) {
      door.node.visible =
          visible.contains(door.door.from) || visible.contains(door.door.to);
    }

    _smoke = throughCamera
        ? view.smokeAt(room)
        : _smoke + (view.smokeAt(room) - _smoke) * (1 - math.exp(-seconds * 3));
    scene.fog.density = _densityOf(_smoke);
    for (final (i, haze) in _haze.indexed) {
      final behind = RoomId.values[room.index <= i ? i + 1 : i];
      final extra = _densityOf(view.smokeAt(behind)) - _densityOf(_smoke);
      haze.update(
        _doors[i].isAjar ? 1 - math.exp(-math.max(0, extra) * 10) : 0,
      );
    }

    // The lights beat red when time or air is nearly up.
    final alarm = view.clockRunning && (view.secondsLeft < 60 || view.air < 30);
    final beat = alarm ? 0.5 + 0.5 * math.sin(_time * 4) : 0.0;
    final gateOpen = open.contains(DoorId.yardGate);
    for (final MapEntry(key: id, value: nodes) in _rooms.entries) {
      nodes.node.visible = visible.contains(id);
      if (!nodes.node.visible) continue;
      final smoke = view.smokeAt(id);
      _smokeLayers[id]?.update(_time, smoke);
      final lit = 1 - 0.4 * smoke;
      nodes.tint(
        id == RoomId.yard && gateOpen
            ? vm.Vector4(0.72, 1.12, 0.84, 1)
            : vm.Vector4(
                lit,
                lit * (1 - beat * 0.45),
                lit * (1 - beat * 0.5),
                1,
              ),
      );
    }

    _card.update(_time, taken: view.cardTaken);
    _reader.show(
      open.contains(DoorId.foyerLibrary)
          ? SignArt.readerOpen
          : SignArt.readerLocked,
    );
    _mail.show(
      open.contains(DoorId.libraryLab) ? SignArt.secured : SignArt.mail,
    );
    for (final (i, MapEntry(:key, :value)) in _computers.entries.indexed) {
      final cutOff = key == view.isolatedComputer;
      value.show(cutOff ? SignArt.isolated : SignArt.computers[i]);
      _cables[key]!.update(connected: !cutOff);
    }
    _gate.show(gateOpen ? SignArt.gateOpen : SignArt.gate);
    for (final MapEntry(:key, :value) in _marks.entries) {
      value.visible = view.marks.contains(key);
    }
    _assembly.update(seconds, _time, open: gateOpen);
    _person.node.visible = throughCamera;
    if (throughCamera) {
      _person.update(
        seconds,
        x: view.evacueeX,
        z: view.evacueeZ,
        yaw: view.evacueeYaw,
      );
    }
  }

  static double _densityOf(double smoke) => _clearAir + smoke * smoke * 0.4;

  PerspectiveCamera eyeCamera({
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

  /// The view of the camera in [room], for a picture [aspect] times as wide as
  /// it is high. A wide picture sees less height, not more width: past about
  /// 95 degrees everything in the middle looks far away.
  PerspectiveCamera securityCamera(RoomId room, {double aspect = 1.8}) {
    final camera = cameraIn(room);
    return PerspectiveCamera(
      fovRadiansY: 2 * math.atan(math.min(0.56, 1.09 / aspect)),
      position: vm.Vector3(camera.x, camera.y, camera.z),
      target: vm.Vector3(camera.lookX, camera.lookY, camera.lookZ),
      fovFar: 90,
    );
  }

  void _build() {
    final floors = MeshBaker();
    buildFloors(floors);
    _place(floors, tileTexture(across: 1, down: 1));
    final ceilings = MeshBaker(tile: 1.2);
    buildCeilings(ceilings);
    _place(ceilings, tileTexture(across: 1, down: 2));
    final solid = MeshBaker();
    buildWalls(solid);
    furnish(solid);
    buildYard(solid);
    buildTrunk(solid);
    _place(solid, null);
    final far = MeshBaker.plain();
    buildSurroundings(far);
    buildLampPosts(far);
    _place(far, null);
    _rooms[RoomId.yard]!.node.add(buildSky());

    for (final (onWalls, material) in [
      (false, _signs.boards),
      (true, _signs.decals),
    ]) {
      for (final MapEntry(key: room, value: mesh) in buildSigns(
        onWalls: onWalls,
      ).entries) {
        if (!mesh.isEmpty) _rooms[room]!.node.add(mesh.build(material));
      }
    }

    _doors = [
      for (final door in doors)
        DoorFixture(door, _rooms[door.from]!.material(), _signs),
    ];
    _haze = [
      for (final door in doors)
        if (door.id != DoorId.yardGate) HazeFixture(door),
    ];
    scene
      ..addAll(_doors.map((door) => door.node))
      ..addAll(_haze.map((haze) => haze.node))
      ..add(_person.node);

    final clouds = cloudTexture();
    _smokeLayers = {
      for (final room in rooms)
        if (room.id != RoomId.yard) room.id: SmokeFixture(room, clouds),
    };
    for (final MapEntry(key: room, value: layer) in _smokeLayers.entries) {
      _rooms[room]!.node.add(layer.node);
    }

    final foyer = _rooms[RoomId.foyer]!.node;
    final library = _rooms[RoomId.library]!.node;
    final lab = _rooms[RoomId.lab]!.node;
    final cafeteria = _rooms[RoomId.cafeteria]!.node;
    final yard = _rooms[RoomId.yard]!.node;

    _reader = ScreenFixture(
      const [SignArt.readerLocked, SignArt.readerOpen],
      vm.Vector3(1.5, 1.3, 6.226),
      facing(Side.south),
      width: 0.27,
      material: _signs.boards,
    );
    foyer.addAll([_card.node, _reader.node]);

    _mail = ScreenFixture(
      const [SignArt.mail, SignArt.secured],
      vm.Vector3(mailMonitors[1], 1.16, mailScreenZ + 0.002),
      facing(Side.south),
      width: monitorWidth,
      material: _signs.boards,
    );
    library.add(_mail.node);

    final computers = devicesIn(RoomId.lab).toList();
    _computers = {
      for (final (i, computer) in computers.indexed)
        computer.id: ScreenFixture(
          [SignArt.computers[i], SignArt.isolated],
          vm.Vector3(computer.x - 0.032, monitorHeight, computer.z),
          facing(Side.west),
          width: monitorWidth,
          material: _signs.boards,
        ),
    };
    _cables = {
      for (final computer in computers) computer.id: CableFixture(computer),
    };
    lab
      ..addAll(_computers.values.map((screen) => screen.node))
      ..addAll(_cables.values.map((cable) => cable.node));

    cafeteria.add(
      ScreenFixture(
        const [SignArt.badge],
        vm.Vector3(7.558, 1.38, -14.9),
        facing(Side.east),
        width: 0.6,
        material: _signs.boards,
      ).node,
    );

    _gate = ScreenFixture(
      const [SignArt.gate, SignArt.gateOpen],
      vm.Vector3(0.708, 1.32, -10.4),
      facing(Side.east),
      width: 0.36,
      material: _signs.boards,
    );
    yard.addAll([_gate.node, _assembly.node]);

    final amber = UnlitMaterial()
      ..baseColorFactor = const Rgba(1, 0.70, 0.20).toLinearRgba();
    _marks = {
      for (final device in devices) device.id: buildMarkFrame(device, amber),
    };
    for (final device in devices) {
      _rooms[device.room]!.node.add(_marks[device.id]!);
    }
  }

  /// Adds the baked shapes to their rooms, with [picture] repeated over them.
  void _place(MeshBaker mesh, Texture2D? picture) {
    mesh
        .build((room) => _rooms[room]!.material(picture))
        .forEach((room, node) => _rooms[room]!.node.add(node));
  }
}

/// What belongs to one room, and the materials that show its baked light.
class _RoomNodes {
  final Node node = Node();
  final List<UnlitMaterial> _materials = [];

  UnlitMaterial material([Texture2D? picture]) {
    final material = UnlitMaterial(colorTexture: picture);
    _materials.add(material);
    return material;
  }

  void tint(vm.Vector4 light) {
    for (final material in _materials) {
      material.baseColorFactor = light;
    }
  }
}
