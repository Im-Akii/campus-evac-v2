import 'dart:math' as math;

import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter/foundation.dart';

import 'material.dart';
import 'theme.dart';

/// Where somebody stands and which way they face.
typedef Pose = ({double x, double z, int floor, double yaw});

/// Where everything goes on the plan of one level. With two floors, the first
/// floor is drawn above the ground floor. The grounds have a plan of their own.
class PlanLayout {
  PlanLayout._(this.areas);

  static final Map<(Level, bool), PlanLayout> _made = {};

  factory PlanLayout.of(Level level, {bool grounds = false}) =>
      _made.putIfAbsent(
        (level, grounds),
        () => PlanLayout._(_areasOf(level, grounds: grounds)),
      );

  /// What part of each floor is shown, from top to bottom.
  final List<(int floor, Rect2 area)> areas;

  static const _gap = 2.6;

  static List<(int, Rect2)> _areasOf(Level level, {required bool grounds}) {
    const edge = 0.7;
    Rect2 around(int floor) {
      final here = [
        for (final room in rooms)
          if (room.isOn(floor) && _isShown(room.id, level, grounds: grounds))
            room.bounds,
      ];
      double least(double Function(Rect2 area) of) =>
          here.map(of).reduce(math.min) - edge;
      double most(double Function(Rect2 area) of) =>
          here.map(of).reduce(math.max) + edge;
      return Rect2(
        least((area) => area.minX),
        least((area) => area.minZ),
        most((area) => area.maxX),
        most((area) => area.maxZ),
      );
    }

    return [
      if (level.opens(RoomId.upperHall)) (1, around(1)),
      (0, around(0)),
    ];
  }

  double get _minX => areas.map((part) => part.$2.minX).reduce(math.min);
  late final double width =
      areas.map((part) => part.$2.maxX).reduce(math.max) - _minX;
  late final double height =
      areas.fold(0.0, (sum, part) => sum + part.$2.depth) +
      _gap * (areas.length - 1);

  /// Where a place on the campus is on the plan, in metres from its corner.
  Offset at(double x, double z, [int floor = 0]) {
    var top = 0.0;
    for (final (on, area) in areas) {
      if (on == floor || on == 0) {
        return Offset(x - _minX, top + z - area.minZ);
      }
      top += area.depth + _gap;
    }
    return Offset.zero;
  }
}

/// The staircases are on the plan of every level, as they are closed on the
/// first. On the plan of the [grounds] only the main hall is left of the school.
bool _isShown(RoomId room, Level level, {required bool grounds}) {
  final isOutside = room.isOutdoors || room == RoomId.gym;
  if (grounds) return level.opens(room) && (isOutside || room == RoomId.foyer);
  return room == RoomId.yard ||
      !isOutside && (level.opens(room) || room.isStairs);
}

/// The campus as the kind of plan that hangs next to a fire exit, except that
/// the doors, the smoke and the person on it are live.
class FloorPlan extends StatelessWidget {
  const FloorPlan({
    super.key,
    this.level = Level.lockdown,
    this.grounds = false,
    required this.person,
    required this.smoke,
    required this.openDoors,
    this.focus,
    this.wayOut = const [],
    this.devices = const [],
    this.marks = const {},
    this.onMark,
    this.legend = true,
    this.dark = const {},
    this.glide = const Duration(milliseconds: 220),
  });

  final Level level;

  /// Whether it shows what lies around the school instead of the inside.
  final bool grounds;
  final Pose person;
  final Map<RoomId, double> smoke;
  final Set<DoorId> openDoors;

  /// The room with the incident.
  final RoomId? focus;

  /// The corners still ahead of the person, as floor positions.
  final List<Spot> wayOut;

  /// What can be marked. Pressing one calls [onMark] with its name.
  final List<Device> devices;
  final Set<String> marks;
  final ValueChanged<String>? onMark;
  final bool legend;

  /// The rooms without power.
  final Set<RoomId> dark;

  /// How long the person takes to reach a new position on the plan, which
  /// hides that positions arrive a few times a second.
  final Duration glide;

  @override
  Widget build(BuildContext context) {
    final layout = PlanLayout.of(level, grounds: grounds);
    final at = roomAt(person.x, person.z, person.floor)?.label ?? 'doorway';
    return AspectRatio(
      aspectRatio: layout.width / layout.height,
      child: LayoutBuilder(
        builder: (context, box) {
          final scale = box.maxWidth / layout.width;
          return Stack(
            children: [
              Positioned.fill(
                child: Semantics(
                  label: 'Floor plan. The evacuee is in the $at.',
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _BuildingPainter(
                        level: level,
                        grounds: grounds,
                        dark: dark,
                        scale: scale,
                        openDoors: openDoors,
                        focus: focus,
                        smoke: {
                          for (final MapEntry(:key, :value) in smoke.entries)
                            key: (value * 100).round() / 100,
                        },
                      ),
                    ),
                  ),
                ),
              ),
              if (devices.isNotEmpty)
                Positioned.fill(
                  child: CustomMultiChildLayout(
                    delegate: _DeviceLayout(devices, layout, scale),
                    children: [
                      for (final device in devices)
                        LayoutId(
                          id: device.id,
                          child: _DeviceButton(
                            device.id,
                            small: scale < 16,
                            marked: marks.contains(device.id),
                            onPressed: onMark == null
                                ? null
                                : () => onMark!(device.id),
                          ),
                        ),
                    ],
                  ),
                ),
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: TweenAnimationBuilder(
                      tween: _PoseTween(end: person),
                      duration: glide,
                      builder: (context, pose, _) => CustomPaint(
                        painter: _PersonPainter(layout, scale, pose, wayOut),
                      ),
                    ),
                  ),
                ),
              ),
              // Beside the courtyard there is an empty corner for it.
              if (legend)
                Positioned(
                  left: layout.at(17.6, 0).dx * scale,
                  top: layout.at(0, 6.4).dy * scale,
                  width: 12.6 * scale,
                  height: 23 * scale,
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.topLeft,
                    child: _Legend(),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// The way from one room to another, or out: along the middle of the corridors
/// and halls, and through the doors. With [stairs], by that staircase.
List<Spot> wayFrom(
  RoomId from, {
  RoomId? to,
  Level level = Level.lockdown,
  RoomId? stairs,
}) {
  final way = <Spot>[];
  final goal = to ?? level.exitRoom;
  final route =
      routeBetween(
        from,
        goal,
        usable: (door) =>
            level.uses(door) && isByStairs(door, stairs, from: from),
      ) ??
      const [];
  var room = from;
  void add(double x, double z, int floor) =>
      way.add((x: x, z: z, floor: floor));
  for (final door in route) {
    if (room.isStairs) {
      final side = roomById(room).bounds.centerX.sign;
      final floors = door.floor == 1 ? [0, 1] : [1, 0];
      for (final floor in floors) {
        add(side * (floor == 0 ? 28.5 : 25.5), -8.7, floor);
      }
    } else if (room.isCorridor || room == RoomId.foyer) {
      if (way.isNotEmpty) add(way.last.x, 2, door.floor);
      if (door.alongX) add(door.x, 2, door.floor);
    }
    add(door.x, door.z, door.floor);
    room = door.across(room);
  }
  if (goal == level.exitRoom) add(assemblyX, level.assemblyZ, 0);
  return way;
}

class _PoseTween extends Tween<Pose> {
  _PoseTween({required Pose end}) : super(end: end);

  @override
  Pose lerp(double t) {
    final from = begin!;
    final to = end!;
    // The short way round, so that passing north does not spin the arrow.
    var turn = (to.yaw - from.yaw) % (2 * math.pi);
    if (turn > math.pi) turn -= 2 * math.pi;
    return (
      x: from.x + (to.x - from.x) * t,
      z: from.z + (to.z - from.z) * t,
      floor: to.floor,
      yaw: from.yaw + turn * t,
    );
  }
}

/// Puts each device's button next to it, on the side where it does not cover
/// the spot the evacuee stands on to use it.
class _DeviceLayout extends MultiChildLayoutDelegate {
  _DeviceLayout(this.devices, this.layout, this.scale);

  final List<Device> devices;
  final PlanLayout layout;
  final double scale;

  @override
  void performLayout(Size size) {
    for (final device in devices) {
      final child = layoutChild(device.id, BoxConstraints.loose(size));
      final at =
          layout.at(device.x, device.z, roomById(device.room).floor) * scale;
      // The pin in the button is this far from its edge.
      const pin = 12.0;
      final left = switch (device.kind) {
        DeviceKind.cardReader ||
        DeviceKind.gateRelease ||
        DeviceKind.accountTerminal => at.dx - pin,
        // Beside whoever stands in front of it.
        DeviceKind.gatePanel || DeviceKind.gateTerminal => at.dx + 14,
        _ => at.dx - child.width / 2,
      };
      positionChild(
        device.id,
        Offset(
          left.clamp(0, math.max(0, size.width - child.width)),
          (switch (device.kind) {
            DeviceKind.gateRelease => at.dy + 0.5 * scale,
            // Clear of the lock in the gate, or of whoever stands there.
            DeviceKind.gatePanel ||
            DeviceKind.gateTerminal => at.dy - 2 - child.height,
            DeviceKind.wifiScanner => at.dy - 12 - child.height,
            _ => at.dy - child.height / 2,
          }).clamp(0, size.height - child.height),
        ),
      );
    }
  }

  @override
  bool shouldRelayout(_DeviceLayout old) =>
      old.scale != scale ||
      old.layout != layout ||
      !listEquals(old.devices, devices);
}

class _DeviceButton extends StatelessWidget {
  const _DeviceButton(
    this.id, {
    required this.small,
    required this.marked,
    required this.onPressed,
  });

  final String id;

  /// On a small plan, the computers are too close together for full size.
  final bool small;
  final bool marked;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: marked ? 'Remove the marker' : 'Mark for your partner',
    waitDuration: const Duration(milliseconds: 500),
    child: Material(
      color: marked ? Sign.amber : Sign.night,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(5),
        side: BorderSide(color: marked ? Sign.amber : Sign.bright),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(5),
        child: Padding(
          padding: small
              ? const EdgeInsets.fromLTRB(4, 4, 5, 2)
              : const EdgeInsets.fromLTRB(5, 4, 7, 3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                marked ? Icons.place : Icons.place_outlined,
                size: small ? 13 : 15,
                color: marked ? Sign.night : Sign.bright,
              ),
              SizedBox(width: small ? 1 : 3),
              Text(
                id,
                semanticsLabel: marked ? 'Remove the marker: $id' : 'Mark $id',
                style: strong(
                  small ? 11.5 : 13,
                  marked ? Sign.night : Sign.text,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget entry(IconData icon, Color color, String label) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 7),
          Text(label, style: plain(14, Sign.text)),
        ],
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 22,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            entry(Icons.navigation, Sign.bright, 'Evacuee'),
            entry(Icons.more_horiz, Sign.bright, 'The way'),
            entry(Icons.cloud, const Color(0xFF9BA8A1), 'Smoke'),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            entry(Icons.lock, Sign.red, 'Locked'),
            entry(Icons.lock_open, Sign.bright, 'Open'),
            entry(Icons.place, Sign.amber, 'Marked'),
          ],
        ),
      ],
    );
  }
}

/// Where some rooms' names go, clear of their furniture and devices. The others
/// are in the middle.
const _labels = {
  RoomId.foyer: Offset(0.6, 6.4),
  RoomId.library: Offset(-14.4, -5.4),
  RoomId.lab: Offset(-1, -5.7),
  RoomId.cafeteria: Offset(14.6, -4.4),
  RoomId.yard: Offset(0, 28),
  RoomId.gym: Offset(-26, 25.6),
  RoomId.field: Offset(-15, 52),
  RoomId.gate: Offset(0, 82.9),
};

class _BuildingPainter extends CustomPainter {
  _BuildingPainter({
    required this.level,
    required this.grounds,
    required this.dark,
    required this.scale,
    required this.openDoors,
    required this.focus,
    required this.smoke,
  });

  final Level level;
  final bool grounds;
  final Set<RoomId> dark;
  final double scale;
  final Set<DoorId> openDoors;
  final RoomId? focus;
  final Map<RoomId, double> smoke;

  static const _smokeColor = Color(0xFFA9B4AE);

  late final PlanLayout _layout = PlanLayout.of(level, grounds: grounds);
  late final List<Room> _shown = [
    for (final room in rooms)
      if (_isShown(room.id, level, grounds: grounds)) room,
  ];
  late final Set<RoomId> _shownIds = {for (final room in _shown) room.id};

  Rect _box(Rect2 area, [int floor = 0]) => Rect.fromPoints(
    _layout.at(area.minX, area.minZ, floor) * scale,
    _layout.at(area.maxX, area.maxZ, floor) * scale,
  );

  @override
  void paint(Canvas canvas, Size size) {
    // The school goes on beyond the plan of its grounds.
    if (grounds) canvas.clipRect(Offset.zero & size);
    final fill = Paint();
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    // The staircases are on both floors.
    final onFloors = [
      for (final (floor, _) in _layout.areas)
        for (final room in _shown)
          if (room.isOn(floor)) (floor, room),
    ];
    for (final (floor, room) in onFloors) {
      fill.color = room.id == focus ? Sign.raised : Sign.night;
      canvas.drawRect(_box(room.bounds, floor), fill);
    }
    for (final item in furniture) {
      final area = item.bounds;
      final room = roomAt(area.centerX, area.centerZ, item.floor);
      if (!_shownIds.contains(room) || !level.opens(room!)) continue;
      final box = _box(area, item.floor);
      final soft = switch (item.kind) {
        FurnitureKind.tree => Radius.circular(box.longestSide),
        FurnitureKind.planter ||
        FurnitureKind.chair => Radius.circular(box.shortestSide / 3),
        _ => const Radius.circular(1.5),
      };
      final shape = RRect.fromRectAndRadius(
        item.kind == FurnitureKind.tree ? box.inflate(scale * 0.9) : box,
        soft,
      );
      canvas
        ..drawRRect(shape, fill..color = const Color(0xFF1E3A2D))
        ..drawRRect(shape, outline..color = Sign.line);
    }
    for (final (floor, room) in onFloors) {
      if (room.id.isStairs) _drawStairs(canvas, _box(room.bounds, floor));
    }
    for (final (floor, room) in onFloors) {
      final thickness = smoke[room.id] ?? 0;
      if (thickness > 0.02) {
        _drawSmoke(canvas, room.id, _box(room.bounds, floor), thickness);
      }
    }

    // Without power, a room is hatched.
    for (final (floor, room) in onFloors) {
      if (dark.contains(room.id)) _drawDark(canvas, _box(room.bounds, floor));
    }

    fill.color = Sign.pale;
    for (final (floor, _) in _layout.areas) {
      for (final wall in walls[floor]) {
        canvas.drawRect(_box(wall, floor), fill);
      }
    }
    if (_shownIds.contains(RoomId.gym)) {
      for (final wall in gymWalls) {
        canvas.drawRect(_box(wall), fill);
      }
    } else {
      // Its wall still closes the courtyard on that side.
      canvas.drawRect(_box(const Rect2(-16.15, 13.85, -15.85, 30.15)), fill);
    }
    fill.color = Sign.green;
    final outside = _shownIds.contains(RoomId.field);
    for (final low in [
      ...yardWalls,
      if (outside) ...fences,
      // The end of the courtyard, either side of its gate.
      if (!outside) ...const [
        Rect2(-15.85, 29.85, -1, 30.15),
        Rect2(1, 29.85, 16.15, 30.15),
      ],
    ]) {
      canvas.drawRect(_box(low), fill);
    }
    if (_shownIds.contains(RoomId.field)) _drawPitch(canvas);
    _drawAssemblyPoint(canvas);
    for (final door in doors) {
      if (!_layout.areas.any((part) => part.$1 == door.floor)) continue;
      if (!_shownIds.contains(door.from) && !_shownIds.contains(door.to)) {
        continue;
      }
      _drawDoor(canvas, door, open: openDoors.contains(door.id));
    }
    for (final (floor, room) in onFloors) {
      _drawLabel(canvas, room, floor);
    }
  }

  void _drawPitch(Canvas canvas) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Sign.line;
    final pitch = _box(const Rect2(-25, 40, 25, 66));
    canvas
      ..drawRect(pitch, line)
      ..drawLine(pitch.topCenter, pitch.bottomCenter, line)
      ..drawCircle(pitch.center, 4.2 * scale, line);
  }

  void _drawDark(Canvas canvas, Rect area) {
    canvas
      ..save()
      ..clipRect(area)
      ..drawRect(area, Paint()..color = const Color(0x8A000000));
    final line = Paint()
      ..color = const Color(0x4D7F9187)
      ..strokeWidth = 1;
    for (var x = area.left - area.height; x < area.right; x += 9) {
      canvas.drawLine(
        Offset(x, area.bottom),
        Offset(x + area.height, area.top),
        line,
      );
    }
    canvas.restore();
  }

  void _drawStairs(Canvas canvas, Rect area) {
    final line = Paint()
      ..color = Sign.line
      ..strokeWidth = 1;
    final top = area.top + area.height * 0.25;
    final bottom = area.bottom - area.height * 0.2;
    for (var i = 0; i <= 10; i++) {
      final y = top + (bottom - top) * i / 10;
      canvas.drawLine(Offset(area.left, y), Offset(area.right, y), line);
    }
    canvas.drawLine(
      Offset(area.center.dx, top),
      Offset(area.center.dx, area.bottom),
      line..strokeWidth = 2,
    );
  }

  /// Puffs that always sit in the same places, so only their thickness moves.
  void _drawSmoke(Canvas canvas, RoomId room, Rect area, double thickness) {
    canvas
      ..save()
      ..clipRect(area)
      ..drawRect(
        area,
        Paint()..color = _smokeColor.withValues(alpha: thickness * 0.3),
      );
    final random = math.Random(room.index);
    final paint = Paint()
      ..color = _smokeColor.withValues(alpha: thickness * 0.28);
    for (var i = 0; i < 16; i++) {
      final center = Offset(
        area.left + random.nextDouble() * area.width,
        area.top + random.nextDouble() * area.height,
      );
      final radius = (0.9 + random.nextDouble() * 1.3) * scale;
      for (final offset in const [
        Offset.zero,
        Offset(0.8, 0.25),
        Offset(-0.7, 0.3),
      ]) {
        canvas.drawCircle(center + offset * radius, radius * 0.75, paint);
      }
    }
    canvas.restore();
  }

  void _drawDoor(Canvas canvas, Door door, {required bool open}) {
    final center = _layout.at(door.x, door.z, door.floor) * scale;
    final half = doorWidth / 2 * scale;
    final along = door.alongX ? Offset(half, 0) : Offset(0, half);
    canvas.drawLine(
      center - along,
      center + along,
      Paint()
        ..color = open ? Sign.green : Sign.red
        ..strokeWidth = math.max(2, (open ? 0.12 : 0.42) * scale),
    );
    final size = math.max(8.0, 0.62 * scale);
    canvas
      ..drawCircle(center, size, Paint()..color = Sign.night)
      ..drawCircle(
        center,
        size,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = open ? Sign.bright : Sign.red,
      );
    _drawIcon(
      canvas,
      open ? Icons.lock_open : Icons.lock,
      center,
      size * 1.25,
      open ? Sign.bright : Sign.red,
    );
  }

  /// Four arrows pointing inward, as on a real assembly point sign.
  void _drawAssemblyPoint(Canvas canvas) {
    // The one of the last level is not on the plan of the school.
    if (level.hasHacker && !grounds) return;
    final center = _layout.at(assemblyX, level.assemblyZ) * scale;
    final radius = assemblyRadius * scale;
    canvas.drawCircle(center, radius, Paint()..color = Sign.green);
    final arrow = Path()
      ..moveTo(radius * 0.2, 0)
      ..lineTo(radius * 0.52, -radius * 0.22)
      ..lineTo(radius * 0.52, -radius * 0.08)
      ..lineTo(radius * 0.8, -radius * 0.08)
      ..lineTo(radius * 0.8, radius * 0.08)
      ..lineTo(radius * 0.52, radius * 0.08)
      ..lineTo(radius * 0.52, radius * 0.22)
      ..close();
    for (var i = 0; i < 4; i++) {
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(math.pi / 4 + i * math.pi / 2)
        ..drawPath(arrow, Paint()..color = Colors.white)
        ..restore();
    }
  }

  void _drawLabel(Canvas canvas, Room place, int floor) {
    final room = place.id;
    final thickness = smoke[room] ?? 0;
    // A corridor is long and flat, and a staircase is narrow.
    final flat = room.isCorridor;
    final size = math.max(flat || room.isStairs ? 10.5 : 12.0, 0.95 * scale);
    TextPainter lettering(String name) => TextPainter(
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: name,
        style: strong(size, room == focus ? Sign.bright : Sign.pale),
        children: [
          if (thickness > 0.02)
            TextSpan(
              // On the stairs there is no space for more than the number.
              text:
                  '${flat ? '  ' : '\n'}${room.isStairs ? '' : 'Smoke '}'
                  '${(thickness * 100).round()}%',
              style: strong(math.max(11, 0.74 * scale)),
            ),
        ],
      ),
    )..layout();
    var painter = lettering(room.label);
    // A narrow room gets its name in two lines.
    if (!flat && painter.width > place.bounds.width * scale - 10) {
      painter.dispose();
      painter = lettering(room.label.replaceFirst(' ', '\n'));
    }
    final spot =
        _labels[room] ?? Offset(place.bounds.centerX, place.bounds.centerZ);
    final center = _layout.at(spot.dx, spot.dy, floor) * scale;
    final box = Rect.fromCenter(
      center: center,
      width: painter.width + 12,
      height: painter.height + 4,
    );
    // Smoke is as light as the letters.
    if (thickness > 0.02) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(4)),
        Paint()..color = Sign.night.withValues(alpha: 0.72),
      );
    }
    painter
      ..paint(canvas, box.topLeft + const Offset(6, 3))
      ..dispose();
    if (room == focus) {
      _drawIcon(
        canvas,
        Icons.warning_amber,
        box.centerLeft - Offset(0.55 * scale, 0),
        math.max(15, 1.15 * scale),
        Sign.amber,
      );
    }
  }

  @override
  bool shouldRepaint(_BuildingPainter old) =>
      old.scale != scale ||
      old.level != level ||
      old.grounds != grounds ||
      old.focus != focus ||
      !setEquals(old.dark, dark) ||
      !setEquals(old.openDoors, openDoors) ||
      !mapEquals(old.smoke, smoke);
}

class _PersonPainter extends CustomPainter {
  _PersonPainter(this.layout, this.scale, this.pose, this.wayOut);

  final PlanLayout layout;
  final double scale;
  final Pose pose;
  final List<Spot> wayOut;

  @override
  void paint(Canvas canvas, Size size) {
    final here = layout.at(pose.x, pose.z, pose.floor) * scale;
    if (wayOut.isNotEmpty) {
      _drawWay(canvas, [
        (here, pose.floor),
        for (final corner in wayOut)
          (layout.at(corner.x, corner.z, corner.floor) * scale, corner.floor),
      ]);
    }
    final radius = math.max(9.0, 0.66 * scale);
    canvas
      ..drawCircle(here, radius * 1.3, Paint()..color = Sign.night)
      ..drawCircle(here, radius * 1.12, Paint()..color = Sign.bright)
      ..save()
      ..translate(here.dx, here.dy)
      ..rotate(pose.yaw);
    _drawIcon(canvas, Icons.navigation, Offset.zero, radius * 1.7, Sign.night);
    canvas.restore();
  }

  void _drawWay(Canvas canvas, List<(Offset, int)> corners) {
    final paint = Paint()
      ..color = Sign.bright.withValues(alpha: 0.75)
      ..strokeWidth = math.max(2, 0.16 * scale)
      ..strokeCap = StrokeCap.round;
    final dash = 0.5 * scale;
    // Starts beside the marker, not under it.
    var next = 1.3 * scale;
    for (var i = 1; i < corners.length; i++) {
      final (from, floor) = corners[i - 1];
      final (to, toFloor) = corners[i];
      final leg = to - from;
      final length = leg.distance;
      // From one floor to the other there is nothing to draw on the plan.
      if (length == 0 || floor != toFloor) continue;
      final way = leg / length;
      while (next < length) {
        canvas.drawLine(
          from + way * next,
          from + way * math.min(next + dash, length),
          paint,
        );
        next += dash * 1.9;
      }
      next -= length;
    }
  }

  @override
  bool shouldRepaint(_PersonPainter old) =>
      old.scale != scale || old.pose != pose || !listEquals(old.wayOut, wayOut);
}

void _drawIcon(
  Canvas canvas,
  IconData icon,
  Offset center,
  double size,
  Color color,
) {
  final painter = TextPainter(
    textDirection: TextDirection.ltr,
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        fontSize: size,
        color: color,
        height: 1,
      ),
    ),
  )..layout();
  painter
    ..paint(canvas, center - painter.size.center(Offset.zero))
    ..dispose();
}
