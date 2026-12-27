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
import 'light.dart';
import 'outside.dart';
import 'signs.dart';
import 'stairwell.dart';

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
    _signs.paint();
  }

  static const _clearAir = 0.006;

  /// Far enough for the houses beyond the sports field.
  static const double _farthest = 175;

  /// Every room that some level opens. All of them are built once, because what
  /// is out of sight costs nothing, and changing the level is free this way.
  static final Set<RoomId> _open = {
    for (final level in Level.playable) ...level.openRooms,
  };

  /// What is left to build.
  late final List<void Function()> _toBuild = [
    _buildSurfaces,
    () => _buildRooms(floor: 0),
    () => _buildRooms(floor: 1),
    _buildOutside,
    _buildDetails,
  ];

  final Scene scene = Scene();
  bool _isDisposed = false;
  final SignSheet _signs = SignSheet();
  final Map<RoomId, _RoomNodes> _rooms = {
    for (final room in RoomId.values) room: _RoomNodes(),
  };
  late final Map<DoorId, DoorFixture> _doors;
  late final List<HazeFixture> _haze;

  /// The front of the school and the grounds, seen from outdoors.
  late final Node _outside;
  late final Map<RoomId, SmokeFixture> _smokeLayers;
  late final Map<String, ScreenFixture> _computers;
  late final Map<String, CableFixture> _cables;
  late final ScreenFixture _mail;
  late final ScreenFixture _reader;
  late final ScreenFixture _gate;
  late final Map<String, Node> _marks;
  final CardFixture _card = CardFixture();
  late final Map<RoomId, AssemblyFixture> _assemblies;
  late final List<LampFixture> _lamps;
  late final ScreenFixture _fieldPanel;
  late final ScreenFixture _terminal;
  final PersonFixture _person = PersonFixture();
  late final ScreenFixture _console;
  late final List<ScreenFixture> _idle;
  double _smoke = 0;

  /// How bright each room is, on the way to how bright it should be.
  final Map<RoomId, vm.Vector4> _light = {};

  /// How dark it is around whoever is looking, from 0 to 1. A torch has to make
  /// up for that.
  double darkness = 0;
  double _time = 0;

  /// Loads and compiles everything the 3D view needs, so the game does not
  /// open on a loading screen.
  ///
  /// It builds one part at a time, so that the lobby keeps running.
  Future<void> prepare() async {
    while (_toBuild.isNotEmpty) {
      _toBuild.removeAt(0)();
      await Future<void>.delayed(const Duration(milliseconds: 30));
    }
    if (_isDisposed) return;
    try {
      final start = eyeCamera(
        x: spawnX,
        z: spawnZ,
        floor: 0,
        yaw: 0,
        pitch: 0,
        walked: 0,
      );
      await scene.warmUp([RenderView(camera: start)], includeOffscreen: true);
    } catch (_) {
      // The 3D view loads again when it opens, and offers a retry if it fails.
    }
  }

  void dispose() {
    _isDisposed = true;
    _toBuild.clear();
    scene.dispose();
  }

  /// Builds what is left at once, for somebody who starts right away.
  void _finish() {
    while (_toBuild.isNotEmpty) {
      _toBuild.removeAt(0)();
    }
  }

  /// Gets ready for the evacuee's view on a screen with this many [pixels].
  /// It starts with as many as an ordinary laptop draws in time. From there the
  /// engine sharpens the picture while frames are on time, and gives up some
  /// sharpness when they run late.
  void showWalk(Size pixels) {
    _finish();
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
    _finish();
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
    for (final door in _doors.values) {
      final place = door.door;
      door.update(
        seconds,
        open: open.contains(place.id),
        held: view.holdsOpen(place) || _isAt(place, view),
      );
    }

    final visible = _seenFrom(room);
    for (final door in _doors.values) {
      door.node.visible =
          visible.contains(door.door.from) || visible.contains(door.door.to);
    }
    _outside.visible = visible.any((room) => room.isOutdoors);

    _smoke = throughCamera
        ? view.smokeAt(room)
        : _smoke + (view.smokeAt(room) - _smoke) * (1 - math.exp(-seconds * 3));
    final dark = !view.hasPower(room)
        ? 1.0
        : view.level.hasBlackout && zoneOf(room) == null && !room.isOutdoors
        ? 0.35
        : 0.0;
    darkness = throughCamera
        ? 0
        : darkness + (dark - darkness) * (1 - math.exp(-seconds * 5));
    // The torch does not reach far, and what it does not reach is black.
    scene.fog
      ..density = _densityOf(_smoke) + darkness * 0.05
      ..color = _fogColor * (1 - 0.86 * darkness);
    for (final haze in _haze) {
      final door = haze.door;
      final fixture = _doors[door.id]!;
      if (!door.joins(room) || !fixture.isAjar) {
        haze.update(0);
        continue;
      }
      final behind = view.smokeAt(door.across(room));
      final extra = _densityOf(behind) - _densityOf(_smoke);
      haze.update(1 - math.exp(-math.max(0, extra) * 10));
    }

    // The lights beat red when time or air is nearly up.
    final alarm = view.clockRunning && (view.secondsLeft < 60 || view.air < 30);
    final beat = alarm ? 0.5 + 0.5 * math.sin(_time * 4) : 0.0;
    final free = open.contains(DoorId.front);
    for (final MapEntry(key: id, value: nodes) in _rooms.entries) {
      nodes.node.visible = visible.contains(id);
      if (!nodes.node.visible) continue;
      final smoke = view.smokeAt(id);
      _smokeLayers[id]?.update(_time, smoke);
      final lit = 1 - 0.4 * smoke;
      final power = _powerIn(id, view);
      final light = _light.update(
        id,
        (now) => now + (power - now) * (1 - math.exp(-seconds * 6)),
        ifAbsent: () => power,
      );
      nodes.tint(
        id == RoomId.yard && free
            ? vm.Vector4(0.94, 1.06, 0.94, 1)
            : vm.Vector4(
                lit * light.x,
                lit * light.y * (1 - beat * 0.45),
                lit * light.z * (1 - beat * 0.5),
                1,
              ),
      );
    }

    _card.update(_time, taken: view.cardTaken);
    _reader.show(
      open.contains(DoorId.hallWest)
          ? SignArt.readerOpen
          : SignArt.readerLocked,
    );
    SignArt? lit(RoomId room, SignArt art) => view.hasPower(room) ? art : null;
    _mail.show(
      lit(
        RoomId.library,
        view.roomsSecured > 0 && view.missionRoom != RoomId.library
            ? SignArt.secured
            : SignArt.mail,
      ),
    );
    for (final screen in _idle) {
      screen.show(lit(RoomId.library, SignArt.idle));
    }
    _console.show(lit(RoomId.broadcast, SignArt.calls));
    for (final (i, MapEntry(:key, :value)) in _computers.entries.indexed) {
      final cutOff = key == view.isolatedComputer;
      value.show(
        lit(RoomId.lab, cutOff ? SignArt.isolated : SignArt.computers[i]),
      );
      _cables[key]!.update(connected: !cutOff);
    }
    _gate.show(free ? SignArt.gateOpen : SignArt.gate);
    _fieldPanel.show(
      open.contains(DoorId.fieldGate) ? SignArt.panelOpen : SignArt.panelLocked,
    );
    _terminal.show(
      open.contains(DoorId.mainGate) ? SignArt.terminalOpen : SignArt.terminal,
    );
    for (final MapEntry(:key, :value) in _marks.entries) {
      value.visible = view.marks.contains(key);
    }
    final out =
        view.step == MissionStep.evacuate || view.phase == GamePhase.escaped;
    for (final MapEntry(:key, :value) in _assemblies.entries) {
      // Only the one of this level.
      value.node.visible = key == view.level.exitRoom;
      value.update(seconds, _time, open: out);
    }
    for (final lamps in _lamps) {
      lamps.update(seconds, open: out);
    }
    _person.node.visible = throughCamera;
    if (throughCamera) {
      _person.update(
        seconds,
        x: view.evacueeX,
        z: view.evacueeZ,
        floor: view.evacueeFloor,
        yaw: view.evacueeYaw,
      );
    }
  }

  /// Whether the evacuee is close enough to push [door] open.
  bool _isAt(Door door, GameView view) {
    if (view.evacueeFloor != door.floor) return false;
    final dx = view.evacueeX - door.x;
    final dz = view.evacueeZ - door.z;
    return dx * dx + dz * dz < 2.6 * 2.6;
  }

  /// The light in a room: full, weak and red in an emergency, or next to none.
  static vm.Vector4 _powerIn(RoomId room, GameView view) {
    if (!view.level.hasBlackout || room.isOutdoors) {
      return vm.Vector4(1, 1, 1, 1);
    }
    if (zoneOf(room) == null) return vm.Vector4(0.66, 0.42, 0.36, 1);
    return view.hasPower(room)
        ? vm.Vector4(1, 1, 1, 1)
        : vm.Vector4(0.44, 0.47, 0.52, 1);
  }

  /// The rooms somebody in [room] can see into: through one open door after the
  /// other, but no further than three.
  Set<RoomId> _seenFrom(RoomId room) {
    final seen = {room};
    var edge = {room};
    for (var doors = 0; doors < 3; doors++) {
      final next = <RoomId>{};
      for (final from in edge) {
        for (final door in doorsOf[from]!) {
          if (!(_doors[door.id]?.isAjar ?? false)) continue;
          final beyond = door.across(from);
          if (seen.add(beyond)) next.add(beyond);
        }
      }
      edge = next;
    }
    return seen;
  }

  static final vm.Vector3 _fogColor = vm.Vector3(
    smokeColor.toLinearRgba().x,
    smokeColor.toLinearRgba().y,
    smokeColor.toLinearRgba().z,
  );

  static double _densityOf(double smoke) => _clearAir + smoke * smoke * 0.4;

  PerspectiveCamera eyeCamera({
    required double x,
    required double z,
    required int floor,
    required double yaw,
    required double pitch,
    required double walked,
  }) {
    final eye = vm.Vector3(
      x,
      heightAt(x, z, floor) + _eyeHeight + math.sin(walked * 3.6) * 0.03,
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
      fovFar: _farthest,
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
      fovFar: _farthest,
    );
  }

  void _buildSurfaces() {
    final floors = MeshBaker(only: _open);
    buildFloors(floors);
    _place(floors, tileTexture(across: 1, down: 1));
    final ceilings = MeshBaker(tile: 1.2, only: _open);
    buildCeilings(ceilings);
    _place(ceilings, tileTexture(across: 1, down: 2));
  }

  void _buildRooms({required int floor}) {
    final mesh = MeshBaker(
      only: {
        for (final room in _open)
          if (roomById(room).floor == floor) room,
      },
    );
    buildWalls(mesh);
    furnish(mesh);
    if (floor == 0) {
      buildTrunk(mesh);
      if (_open.contains(RoomId.westStairs)) buildStairs(mesh);
    }
    _place(mesh, null);
  }

  void _buildOutside() {
    final ground = MeshBaker(only: _open, grid: 1);
    buildYard(ground);
    _place(ground, null);
    final far = MeshBaker.plain();
    buildOutside(far);
    buildLampPosts(far);
    _outside = far.buildOne(UnlitMaterial())..add(buildSky());
    scene.add(_outside);
  }

  /// Signs, doors, screens and everything else that can change.
  void _buildDetails() {
    for (final (onWalls, material) in [
      (false, _signs.boards),
      (true, _signs.decals),
    ]) {
      for (final MapEntry(key: room, value: mesh) in buildSigns(
        onWalls: onWalls,
      ).entries) {
        if (mesh.isEmpty || !_open.contains(room)) continue;
        _rooms[room]!.node.add(mesh.build(material));
      }
    }

    _doors = {
      for (final door in doors)
        if (_open.contains(door.from) || _open.contains(door.to))
          door.id: DoorFixture(door, _rooms[door.from]!.material(), _signs),
    };
    _haze = [
      for (final door in doors)
        if (_open.contains(door.from) &&
            _open.contains(door.to) &&
            door.kind != DoorKind.gate)
          HazeFixture(door),
    ];
    scene
      ..addAll(_doors.values.map((door) => door.node))
      ..addAll(_haze.map((haze) => haze.node))
      ..add(_person.node);

    final clouds = cloudTexture();
    _smokeLayers = {
      for (final room in rooms)
        if (_open.contains(room.id) && canFill(room.id))
          room.id: SmokeFixture(room, clouds),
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
      vm.Vector3(-5.774, 1.3, 3.7),
      facing(Side.east),
      width: 0.27,
      material: _signs.boards,
    );
    _gate = ScreenFixture(
      const [SignArt.gate, SignArt.gateOpen],
      vm.Vector3(2, 1.35, 13.774),
      facing(Side.north),
      width: 0.38,
      material: _signs.boards,
    );
    foyer.addAll([_card.node, _reader.node, _gate.node]);

    _mail = ScreenFixture(
      const [SignArt.mail, SignArt.secured],
      vm.Vector3(mailMonitors[1], 1.16, mailScreenZ + 0.002),
      facing(Side.south),
      width: monitorWidth,
      material: _signs.boards,
    );
    _idle = [
      for (final x in [mailMonitors.first, mailMonitors.last])
        ScreenFixture(
          const [SignArt.idle],
          vm.Vector3(x, 1.16, mailScreenZ + 0.002),
          facing(Side.south),
          width: monitorWidth,
          material: _signs.boards,
        ),
    ];
    library
      ..add(_mail.node)
      ..addAll(_idle.map((screen) => screen.node));

    final computers = devicesFor(RoomId.lab).toList();
    _computers = {
      for (final (i, computer) in computers.indexed)
        computer.id: ScreenFixture(
          [SignArt.computers[i], SignArt.isolated],
          vm.Vector3(computer.x, monitorHeight, computer.z + 0.032),
          facing(Side.south),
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
        const [SignArt.accounts],
        vm.Vector3(6.558, 1.38, -6.9),
        facing(Side.east),
        width: 0.6,
        material: _signs.boards,
      ).node,
    );

    _assemblies = {
      RoomId.yard: AssemblyFixture(courtyardAssemblyZ, _signs),
      RoomId.gate: AssemblyFixture(farAssemblyZ, _signs),
    };
    _lamps = [LampFixture(courtyardLamps), LampFixture(mainGateLamps)];
    _fieldPanel = ScreenFixture(
      const [SignArt.panelOpen, SignArt.panelLocked],
      vm.Vector3(2.2, 1.35, 29.476),
      facing(Side.north),
      width: 0.38,
      material: _signs.boards,
    );
    _terminal = ScreenFixture(
      const [SignArt.terminal, SignArt.terminalOpen],
      vm.Vector3(2.4, 1.35, 73.276),
      facing(Side.north),
      width: 0.38,
      material: _signs.boards,
    );
    yard.addAll([
      _assemblies[RoomId.yard]!.node,
      _lamps.first.node,
      _fieldPanel.node,
    ]);
    _rooms[RoomId.gate]!.node.add(_assemblies[RoomId.gate]!.node);
    _rooms[RoomId.field]!.node.addAll([_lamps.last.node, _terminal.node]);
    _rooms[RoomId.gym]!.node.add(
      ScreenFixture(
        const [SignArt.wifi],
        vm.Vector3(-25.998, 1.16, 20),
        facing(Side.east),
        width: monitorWidth,
        material: _signs.boards,
      ).node,
    );

    _console = ScreenFixture(
      const [SignArt.calls],
      vm.Vector3(0.6, storeyHeight + monitorHeight + 0.05, -8.718),
      facing(Side.south),
      width: monitorWidth,
      material: _signs.boards,
    );
    if (_open.contains(RoomId.broadcast)) {
      _rooms[RoomId.broadcast]!.node.add(_console.node);
    }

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
