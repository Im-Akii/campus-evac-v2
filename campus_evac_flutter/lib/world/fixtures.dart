import 'dart:math' as math;
import 'dart:typed_data';

import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import 'baked_mesh.dart';
import 'building.dart';
import 'furnishings.dart';
import 'light.dart';
import 'signs.dart';

const _lockedPaint = Rgba(0.62, 0.21, 0.18);
const _openPaint = Rgba(0.18, 0.50, 0.35);

vm.Vector4 _mix(Rgba from, Rgba to, double amount) {
  final a = from.toLinearRgba();
  final b = to.toLinearRgba();
  return a + (b - a) * amount;
}

/// Two sliding leaves that are red while locked. Unlocking turns them green,
/// and then they open.
class DoorFixture {
  DoorFixture(this.door, UnlitMaterial details, SignSheet signs) {
    final gate = door.kind == DoorKind.gate;
    final bottom = door.bottom;
    final along = door.alongX ? vm.Vector3(1, 0, 0) : vm.Vector3(0, 0, 1);
    for (final side in const [-1.0, 1.0]) {
      final leaf = Node();
      final origin = vm.Vector3(door.x, bottom, door.z);
      final middle = along * (side * doorWidth / 4);
      // The leaves are painted white here, and get their colour from [_paint].
      final body = MeshBaker.moving(vm.Vector3.zero(), door.from);
      final fittings = MeshBaker.moving(vm.Vector3.zero(), door.from);
      vm.Vector3 size(double wide, double high, double deep) => door.alongX
          ? vm.Vector3(wide, high, deep)
          : vm.Vector3(deep, high, wide);
      final at = origin + middle;
      const white = Rgba(1, 1, 1);
      if (gate) {
        for (var bar = -3; bar <= 3; bar++) {
          body.box(
            at + along * (bar * 0.145) + vm.Vector3(0, fenceHeight / 2, 0),
            size(0.035, fenceHeight - 0.2, 0.028),
            white,
          );
        }
        for (final y in const [0.2, 1.05, 2.0]) {
          body.box(
            at + vm.Vector3(0, y, 0),
            size(doorWidth / 2 - 0.05, 0.08, 0.05),
            white,
          );
        }
      } else {
        body.box(
          at + vm.Vector3(0, doorHeight / 2, 0),
          size(doorWidth / 2 - 0.012, doorHeight - 0.01, 0.08),
          white,
        );
        fittings
          ..box(
            at + along * (-side * 0.18) + vm.Vector3(0, 1.78, 0),
            size(0.24, 0.72, 0.09),
            Finish.dark,
          )
          ..box(
            at + vm.Vector3(0, 1.05, 0),
            size(0.66, 0.07, 0.15),
            const Rgba(0.78, 0.79, 0.75),
          );
        leaf.add(fittings.buildOne(details));
      }
      leaf.add(body.buildOne(_paint));
      _leaves.add((leaf, along * side));
      node.add(leaf);
    }
    if (gate) return;

    final locks = SignMesh();
    final open = SignMesh();
    final locked = SignMesh();
    // Seen by somebody who goes the right way.
    final front = facing(_sideOf(door));
    final center = vm.Vector3(door.x, bottom, door.z);
    const reveal = wallThickness / 2 + 0.02;
    locks.add(
      SignArt.padlock,
      center + vm.Vector3(0, 1.5, 0) + front * 0.06,
      front,
      width: 0.42,
    );
    // The name of the room behind it, or the way out.
    final ahead = door.id == DoorId.front
        ? SignArt.exit
        : SignArt.nameOf(door.to);
    for (final (mesh, art) in [
      (open, ahead),
      (locked, door.id == DoorId.front ? SignArt.locked : ahead),
    ]) {
      mesh.add(
        art,
        center + vm.Vector3(0, doorHeight + 0.4, 0) + front * reveal,
        front,
        width: art == ahead && ahead != SignArt.exit ? 1.5 : 1.1,
      );
    }
    final back = SignMesh()
      ..add(
        SignArt.nameOf(door.from),
        center + vm.Vector3(0, doorHeight + 0.4, 0) - front * reveal,
        front * -1.0,
        width: 1.5,
      );
    _padlock = locks.build(signs.decals);
    _exit = open.build(signs.boards);
    _locked = locked.build(signs.boards);
    node.addAll([_padlock!, _exit!, _locked!, back.build(signs.boards)]);
  }

  final Door door;
  final Node node = Node();
  final UnlitMaterial _paint = UnlitMaterial();
  final List<(Node, vm.Vector3)> _leaves = [];
  Node? _padlock;
  Node? _exit;
  Node? _locked;
  double _unlocked = 0;
  double _slide = 0;

  /// Whether anything can be seen through the doorway.
  bool get isAjar => _slide > 0.01 || door.kind == DoorKind.gate;

  /// The side of the door that faces the room it leads out of.
  static Side _sideOf(Door door) {
    final from = roomById(door.from).bounds;
    if (door.alongX) return from.centerZ > door.z ? Side.south : Side.north;
    return from.centerX > door.x ? Side.east : Side.west;
  }

  /// An unlocked door that is not [held] open slides shut again.
  void update(double seconds, {required bool open, required bool held}) {
    _unlocked = open ? math.min(1, _unlocked + seconds * 3) : 0;
    if (!open) {
      _slide = 0;
    } else if (_unlocked >= 1) {
      final to = held ? 1 : 0;
      _slide += (to - _slide) * (1 - math.exp(-seconds * (held ? 5 : 2.4)));
    }
    _paint.baseColorFactor = _mix(_lockedPaint, _openPaint, _unlocked);
    for (final (leaf, way) in _leaves) {
      leaf.position = way * (_slide * (doorWidth / 2 - 0.06));
    }
    _padlock?.visible = _unlocked < 0.5;
    _locked?.visible = _unlocked < 0.5;
    _exit?.visible = _unlocked >= 0.5;
  }
}

/// A screen that shows one of several signs.
class ScreenFixture {
  ScreenFixture(
    List<SignArt> arts,
    vm.Vector3 center,
    vm.Vector3 normal, {
    required double width,
    required UnlitMaterial material,
    vm.Vector3? up,
  }) {
    for (final art in arts) {
      final face =
          (SignMesh()..add(art, center, normal, width: width, up: up)).build(
            material,
          )..visible = art == arts.first;
      _faces[art] = face;
      node.add(face);
    }
  }

  final Node node = Node();
  final Map<SignArt, Node> _faces = {};

  /// Null turns it off.
  void show(SignArt? art) {
    for (final MapEntry(:key, :value) in _faces.entries) {
      value.visible = key == art;
    }
  }
}

/// The network cable from the server rack to one computer. It goes dark when
/// the computer is cut off.
class CableFixture {
  CableFixture(Device computer) {
    const y = wallHeight - 0.12;
    const thick = 0.022;
    final mesh = MeshBaker.moving(vm.Vector3.zero(), RoomId.lab);
    final x = computer.x;
    final half = (computer.z + cableTrunkZ) / 2;
    const white = Rgba(1, 1, 1);
    mesh
      ..box(
        vm.Vector3(x, y, half),
        vm.Vector3(thick, thick, (computer.z - cableTrunkZ).abs()),
        white,
        glow: 1,
      )
      ..box(
        vm.Vector3(x, (y + 2.61) / 2, computer.z),
        vm.Vector3(thick, y - 2.61, thick),
        white,
        glow: 1,
      )
      ..box(
        vm.Vector3(x, (2.23 + 1.38) / 2, computer.z),
        vm.Vector3(thick, 2.23 - 1.38, thick),
        white,
        glow: 1,
      )
      ..box(
        vm.Vector3(x, y, cableTrunkZ),
        vm.Vector3.all(0.07),
        white,
        glow: 1,
      );
    node = mesh.buildOne(_material);
  }

  late final Node node;
  final UnlitMaterial _material = UnlitMaterial();

  void update({required bool connected}) => _material.baseColorFactor =
      (connected ? const Rgba(0.30, 0.82, 0.50) : const Rgba(0.40, 0.14, 0.12))
          .toLinearRgba();
}

/// The part of the cable that all computers share.
void buildTrunk(MeshBaker mesh) {
  const green = Rgba(0.30, 0.82, 0.50);
  const y = wallHeight - 0.12;
  mesh
    ..box(
      vm.Vector3((5.45 - 5) / 2, y, cableTrunkZ),
      vm.Vector3(5.45 + 5, 0.022, 0.022),
      green,
      glow: 1,
    )
    ..box(
      vm.Vector3(5.45, (y + 2.1) / 2, cableTrunkZ),
      vm.Vector3(0.022, y - 2.1, 0.022),
      green,
      glow: 1,
    );
}

/// The upright rectangle that a device fills, and which way it faces.
({vm.Vector3 center, Side side, double width, double height}) faceOf(
  Device device,
) {
  final (side, width, height, out) = switch (device.kind) {
    DeviceKind.accessCard => (Side.south, 0.62, 0.4, 0.0),
    DeviceKind.cardReader => (Side.east, 0.42, 0.56, -0.02),
    DeviceKind.mailTerminal => (Side.south, 0.92, 0.66, -0.13),
    DeviceKind.computer => (Side.south, 0.92, 0.66, 0.0),
    DeviceKind.directory => (Side.south, 2.56, 1.86, 0.0),
    DeviceKind.badgeTerminal => (Side.east, 0.96, 1.1, 0.0),
    DeviceKind.gateRelease => (Side.north, 0.56, 0.68, -0.04),
    DeviceKind.backupRack => (Side.south, 2.7, 1.6, 0.02),
    DeviceKind.dutyBoard => (Side.south, 2.56, 1.86, 0.0),
    DeviceKind.broadcastConsole => (Side.south, 0.92, 0.66, 0.0),
    DeviceKind.wifiScanner => (Side.east, 0.92, 0.66, 0.0),
    DeviceKind.gatePanel ||
    DeviceKind.gateTerminal => (Side.north, 0.56, 0.68, 0.02),
  };
  final y = switch (device.kind) {
    DeviceKind.computer || DeviceKind.mailTerminal => monitorHeight + 0.01,
    DeviceKind.directory => 1.75,
    DeviceKind.badgeTerminal => 1.45,
    DeviceKind.gateRelease => 1.35,
    DeviceKind.dutyBoard => 1.75,
    DeviceKind.broadcastConsole => monitorHeight + 0.05,
    DeviceKind.wifiScanner => 1.17,
    _ => device.y,
  };
  return (
    center:
        vm.Vector3(device.x, roomById(device.room).bottom + y, device.z) +
        facing(side) * out,
    side: side,
    width: width,
    height: height,
  );
}

/// An amber frame round every device, shown while the warden marks it.
Node buildMarkFrame(Device device, UnlitMaterial amber) {
  final (:center, :side, :width, :height) = faceOf(device);
  final along = side == Side.south || side == Side.north;
  const bar = 0.035;
  final mesh = MeshBaker.plain();
  const white = Rgba(1, 1, 1);
  for (final edge in const [-1, 1]) {
    mesh
      ..box(
        center + vm.Vector3(0, edge * (height - bar) / 2, 0),
        along ? vm.Vector3(width, bar, bar) : vm.Vector3(bar, bar, width),
        white,
        glow: 1,
      )
      ..box(
        center +
            (along
                ? vm.Vector3(edge * (width - bar) / 2, 0, 0)
                : vm.Vector3(0, 0, edge * (width - bar) / 2)),
        vm.Vector3(bar, height, bar),
        white,
        glow: 1,
      );
  }
  return mesh.buildOne(amber)..visible = false;
}

/// The glowing emergency card on the reception desk.
class CardFixture {
  CardFixture() {
    final card = deviceOf(DeviceKind.accessCard);
    final origin = vm.Vector3(card.x, card.y, card.z);
    final mesh = MeshBaker.moving(origin, RoomId.foyer)
      ..box(
        origin,
        vm.Vector3(0.4, 0.016, 0.26),
        const Rgba(0.36, 0.95, 0.60),
        glow: 1.15,
      )
      ..box(
        origin + vm.Vector3(0, 0.004, -0.06),
        vm.Vector3(0.34, 0.016, 0.05),
        const Rgba(0.08, 0.30, 0.19),
        glow: 1,
      )
      ..box(
        origin + vm.Vector3(-0.1, 0.004, 0.05),
        vm.Vector3(0.1, 0.016, 0.09),
        const Rgba(0.90, 1, 0.93),
        glow: 1.1,
      );
    _origin = origin;
    _card = mesh.buildOne(_material);
    node.add(_card);
  }

  final Node node = Node();
  final UnlitMaterial _material = UnlitMaterial();
  late final vm.Vector3 _origin;
  late final Node _card;

  void update(double time, {required bool taken}) {
    node.visible = !taken;
    _card
      ..position = _origin + vm.Vector3(0, 0.02 * math.sin(time * 2), 0)
      // Leaning towards the side the evacuee comes from.
      ..rotation = vm.Quaternion.axisAngle(vm.Vector3(1, 0, 0), 0.5);
    final light = 0.85 + 0.2 * math.sin(time * 3);
    _material.baseColorFactor = vm.Vector4(light, light, light, 1);
  }
}

/// The circle to stand in at the end, with its sign behind it.
class AssemblyFixture {
  AssemblyFixture(double z, SignSheet signs) {
    final disc = MeshBaker.plain()
      ..prism(
        vm.Vector3(assemblyX, 0.032, z),
        radius: assemblyRadius,
        height: 0.02,
        sides: 40,
        color: const Rgba(1, 1, 1),
        glow: 1,
      );
    final inner = MeshBaker.plain()
      ..prism(
        vm.Vector3(assemblyX, 0.054, z),
        radius: assemblyRadius - 0.14,
        height: 0.006,
        sides: 40,
        color: const Rgba(0.18, 0.40, 0.28),
        glow: 1,
      );
    final behind = z + 1.9;
    final frame = MeshBaker.plain()
      ..box(
        vm.Vector3(assemblyX, 2.35, behind),
        vm.Vector3(1.28, 1.28, 0.08),
        Finish.trim,
      );
    final faces = SignMesh();
    for (final side in const [-1.0, 1.0]) {
      frame.box(
        vm.Vector3(assemblyX + side * 0.45, 1.5, behind),
        vm.Vector3(0.07, 3, 0.07),
        Finish.trim,
      );
      faces.add(
        SignArt.assembly,
        vm.Vector3(assemblyX, 2.35, behind + side * 0.045),
        vm.Vector3(0, 0, side),
        width: 1.2,
      );
    }
    node.addAll([
      disc.buildOne(_ring),
      inner.buildOne(UnlitMaterial()),
      frame.buildOne(UnlitMaterial()),
      faces.build(signs.boards),
    ]);
  }

  final Node node = Node();
  final UnlitMaterial _ring = UnlitMaterial();
  double _open = 0;

  void update(double seconds, double time, {required bool open}) {
    _open = open ? math.min(1, _open + seconds) : 0;
    final pulse = open ? 1 + 0.35 * math.sin(time * 4) : 0.45;
    _ring.baseColorFactor = _mix(_waiting, _ready, _open) * pulse;
  }
}

const _waiting = Rgba(0.95, 0.62, 0.22);
const _ready = Rgba(0.35, 1, 0.58);

/// The bright part of the lamps outdoors. They turn green when the way out is
/// open.
class LampFixture {
  LampFixture(List<vm.Vector3> lamps) {
    final heads = MeshBaker.plain();
    for (final lamp in lamps) {
      heads.box(
        lamp,
        vm.Vector3(0.34, 0.16, 0.34),
        const Rgba(1, 1, 1),
        glow: 1,
      );
    }
    node = heads.buildOne(_material);
  }

  late final Node node;
  final UnlitMaterial _material = UnlitMaterial();
  double _open = 0;

  void update(double seconds, {required bool open}) {
    _open = open ? math.min(1, _open + seconds) : 0;
    _material.baseColorFactor = _mix(_waiting, _ready, _open) * 1.6;
  }
}

void buildLampPosts(MeshBaker mesh) {
  for (final lamp in [...courtyardLamps.skip(2), ...mainGateLamps]) {
    mesh.box(
      vm.Vector3(lamp.x, 1.76, lamp.z),
      vm.Vector3(0.09, 3.52, 0.09),
      Finish.trim,
    );
  }
}

/// The evacuee as the cameras see them: a plain figure in a safety vest.
class PersonFixture {
  PersonFixture() {
    const trousers = Rgba(0.24, 0.28, 0.33);
    const vest = Rgba(0.62, 0.92, 0.42);
    const sleeve = Rgba(0.36, 0.42, 0.46);
    const skin = Rgba(0.76, 0.60, 0.48);
    final material = UnlitMaterial();
    final body = MeshBaker.plain()
      ..box(vm.Vector3(0, 1.12, 0), vm.Vector3(0.42, 0.6, 0.24), vest)
      ..box(
        vm.Vector3(0, 1.08, 0),
        vm.Vector3(0.43, 0.07, 0.25),
        const Rgba(0.95, 0.97, 0.92),
      )
      ..box(vm.Vector3(0, 1.47, 0), vm.Vector3(0.12, 0.1, 0.12), skin)
      ..prism(
        vm.Vector3(0, 1.5, 0),
        radius: 0.12,
        topRadius: 0.1,
        height: 0.26,
        color: skin,
      )
      ..box(
        vm.Vector3(0, 1.75, 0.02),
        vm.Vector3(0.23, 0.08, 0.24),
        const Rgba(0.22, 0.17, 0.14),
      );
    node.add(body.buildOne(material));
    for (final side in const [-1.0, 1.0]) {
      final leg = MeshBaker.plain()
        ..box(vm.Vector3(0, -0.4, 0), vm.Vector3(0.16, 0.8, 0.18), trousers)
        ..box(
          vm.Vector3(0, -0.78, -0.05),
          vm.Vector3(0.16, 0.08, 0.28),
          const Rgba(0.12, 0.13, 0.14),
        );
      final arm = MeshBaker.plain()
        ..box(vm.Vector3(0, -0.24, 0), vm.Vector3(0.1, 0.5, 0.13), sleeve)
        ..box(vm.Vector3(0, -0.53, 0), vm.Vector3(0.09, 0.1, 0.1), skin);
      final hip = leg.buildOne(material)
        ..position = vm.Vector3(side * 0.11, 0.83, 0);
      final shoulder = arm.buildOne(material)
        ..position = vm.Vector3(side * 0.27, 1.38, 0);
      _swing
        ..add((hip, side))
        ..add((shoulder, -side));
      node.addAll([hip, shoulder]);
    }
    node.visible = false;
  }

  final Node node = Node();
  final List<(Node, double)> _swing = [];
  vm.Vector3 _at = vm.Vector3.zero();
  double _yaw = 0;
  double _stride = 0;
  double _pace = 0;

  /// Moves the figure smoothly to where the server says the evacuee is.
  void update(
    double seconds, {
    required double x,
    required double z,
    required int floor,
    required double yaw,
  }) {
    final target = vm.Vector3(x, heightAt(x, z, floor), z);
    final gap = (target - _at).length;
    final before = _at;
    _at = gap > 3
        ? target
        : _at + (target - _at) * (1 - math.exp(-seconds * 9));
    var turn = (yaw - _yaw) % (2 * math.pi);
    if (turn > math.pi) turn -= 2 * math.pi;
    _yaw += turn * (1 - math.exp(-seconds * 9));
    final moved = gap > 3 ? 0.0 : (_at - before).length;
    _stride += moved * 4.4;
    final pace = seconds > 0
        ? (moved / seconds / walkSpeed).clamp(0.0, 1.4)
        : 0;
    _pace += (pace - _pace) * (1 - math.exp(-seconds * 8));
    node
      ..position = _at
      ..rotation = vm.Quaternion.axisAngle(vm.Vector3(0, 1, 0), -_yaw);
    for (final (limb, side) in _swing) {
      limb.rotation = vm.Quaternion.axisAngle(
        vm.Vector3(1, 0, 0),
        side * 0.6 * _pace * math.sin(_stride),
      );
    }
  }
}

/// Smoke under the ceiling of one room, which sinks as it gets thicker, and a
/// haze in the doorway for whoever looks in from outside.
class SmokeFixture {
  SmokeFixture(Room room, Texture2D noise) : _top = room.top {
    final area = room.bounds;
    const inset = wallThickness / 2;
    _layer = _quad(
      [
        vm.Vector3(area.minX + inset, 0, area.minZ + inset),
        vm.Vector3(area.maxX - inset, 0, area.minZ + inset),
        vm.Vector3(area.maxX - inset, 0, area.maxZ - inset),
        vm.Vector3(area.minX + inset, 0, area.maxZ - inset),
      ],
      scale: 1 / 7,
      material: _material..baseColorTexture = noise,
    );
    node.add(_layer);
  }

  final double _top;
  final Node node = Node();
  late final Node _layer;
  final UnlitMaterial _material = UnlitMaterial()
    ..alphaMode = AlphaMode.blend
    ..doubleSided = true;

  void update(double time, double smoke) {
    node.visible = smoke > 0.02;
    if (!node.visible) return;
    _layer.position = vm.Vector3(0, _top - 0.1 - smoke * 1.35, 0);
    final color = smokeColor.toLinearRgba();
    _material.baseColorFactor = vm.Vector4(
      color.x,
      color.y,
      color.z,
      math.min(1, smoke * 1.6),
    );
    _material.baseColorTextureTransform.offset = vm.Vector2(
      time * 0.012,
      time * 0.008,
    );
  }
}

const Rgba smokeColor = Rgba(0.34, 0.37, 0.35);

/// A see-through sheet across a doorway, as thick as the smoke behind it.
class HazeFixture {
  HazeFixture(this.door) {
    final area = door.bounds;
    final y = door.bottom;
    final (from, to) = door.alongX
        ? (vm.Vector3(area.minX, y, door.z), vm.Vector3(area.maxX, y, door.z))
        : (vm.Vector3(door.x, y, area.minZ), vm.Vector3(door.x, y, area.maxZ));
    final up = vm.Vector3(0, doorHeight, 0);
    node = _quad([from, to, to + up, from + up], material: _material)
      ..visible = false;
  }

  final Door door;
  late final Node node;
  final UnlitMaterial _material = UnlitMaterial()
    ..alphaMode = AlphaMode.blend
    ..doubleSided = true;

  void update(double thickness) {
    node.visible = thickness > 0.02;
    final color = smokeColor.toLinearRgba();
    _material.baseColorFactor = vm.Vector4(
      color.x,
      color.y,
      color.z,
      thickness,
    );
  }
}

Node _quad(
  List<vm.Vector3> corners, {
  required UnlitMaterial material,
  double scale = 1,
}) => Node(
  mesh: Mesh(
    MeshGeometry.fromArrays(
      positions: Float32List.fromList([
        for (final at in corners) ...[at.x, at.y, at.z],
      ]),
      texCoords: Float32List.fromList([
        for (final at in corners) ...[at.x * scale, at.z * scale],
      ]),
      indices: const [0, 1, 2, 0, 2, 3],
      retainCpuData: false,
    ),
    material,
  ),
);

/// Soft, cloudy noise that repeats without a seam.
Texture2D cloudTexture() {
  const size = 128;
  final random = math.Random(3);
  final alpha = Float64List(size * size);
  var strength = 0.55;
  for (var cells = 4; cells <= 32; cells *= 2) {
    final grid = [
      for (var i = 0; i < cells * cells; i++) random.nextDouble(),
    ];
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        final gx = x * cells / size;
        final gy = y * cells / size;
        final left = gx.floor();
        final top = gy.floor();
        double smooth(double t) => t * t * (3 - 2 * t);
        final fx = smooth(gx - left);
        final fy = smooth(gy - top);
        double at(int x, int y) => grid[(y % cells) * cells + x % cells];
        final upper = at(left, top) * (1 - fx) + at(left + 1, top) * fx;
        final lower = at(left, top + 1) * (1 - fx) + at(left + 1, top + 1) * fx;
        alpha[y * size + x] += (upper * (1 - fy) + lower * fy) * strength;
      }
    }
    strength /= 2;
  }
  final pixels = Uint8List(size * size * 4);
  for (var i = 0; i < size * size; i++) {
    final thick = ((alpha[i] - 0.3) * 2.2).clamp(0.12, 1.0);
    pixels
      ..[i * 4] = 255
      ..[i * 4 + 1] = 255
      ..[i * 4 + 2] = 255
      ..[i * 4 + 3] = (thick * 255).round();
  }
  return Texture2D.fromPixels(pixels, size, size);
}
