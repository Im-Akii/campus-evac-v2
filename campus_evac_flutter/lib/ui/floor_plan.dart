import 'dart:math' as math;

import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter/foundation.dart';

import 'material.dart';
import 'theme.dart';

/// Where somebody stands and which way they face.
typedef Pose = ({double x, double z, double yaw});

const double _minX = -7.6;
const double _maxX = 19.6;
const double _minZ = -18.6;
const double _maxZ = 14.6;

/// The campus as the kind of plan that hangs next to a fire exit, except that
/// the doors, the smoke and the person on it are live.
class FloorPlan extends StatelessWidget {
  const FloorPlan({
    super.key,
    required this.person,
    required this.smoke,
    required this.openDoors,
    this.focus,
    this.wayOut = const [],
    this.devices = const [],
    this.marks = const {},
    this.onMark,
    this.legend = true,
    this.glide = const Duration(milliseconds: 220),
  });

  final Pose person;
  final Map<RoomId, double> smoke;
  final Set<DoorId> openDoors;

  /// The room with the incident.
  final RoomId? focus;

  /// The corners still ahead of the person, as floor positions.
  final List<Offset> wayOut;

  /// What can be marked. Pressing one calls [onMark] with its name.
  final List<Device> devices;
  final Set<String> marks;
  final ValueChanged<String>? onMark;
  final bool legend;

  /// How long the person takes to reach a new position on the plan, which
  /// hides that positions arrive a few times a second.
  final Duration glide;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: (_maxX - _minX) / (_maxZ - _minZ),
    child: LayoutBuilder(
      builder: (context, box) {
        final scale = box.maxWidth / (_maxX - _minX);
        return Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                label:
                    'Floor plan. The evacuee is in the '
                    '${roomAt(person.x, person.z)?.label ?? 'doorway'}.',
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _BuildingPainter(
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
                  delegate: _DeviceLayout(devices, scale),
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
                      painter: _PersonPainter(scale, pose, wayOut),
                    ),
                  ),
                ),
              ),
            ),
            // Outside the building there is an empty corner for it.
            if (legend)
              Positioned(
                left: _at(5.3, 0, scale).dx,
                top: _at(0, 7.4, scale).dy,
                right: 0,
                bottom: 0,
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

Offset _at(double x, double z, double scale) =>
    Offset((x - _minX) * scale, (z - _minZ) * scale);

/// The way out from [from], along the lanes between the furniture.
List<Offset> wayOutFrom(RoomId from) => const [
  [Offset(0, 6)],
  [Offset(0, 0), Offset(7, 0)],
  [Offset(13, 0), Offset(13, -6)],
  [Offset(13, -12), Offset(7, -12)],
  [Offset(assemblyX, assemblyZ)],
].skip(from.index).expand((corners) => corners).toList();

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
      yaw: from.yaw + turn * t,
    );
  }
}

/// Puts each device's button next to it, on the side where it does not cover
/// the spot the evacuee stands on to use it.
class _DeviceLayout extends MultiChildLayoutDelegate {
  _DeviceLayout(this.devices, this.scale);

  final List<Device> devices;
  final double scale;

  @override
  void performLayout(Size size) {
    for (final device in devices) {
      final child = layoutChild(device.id, BoxConstraints.loose(size));
      final at = _at(device.x, device.z, scale);
      // The pin in the button is this far from its edge.
      const pin = 12.0;
      final left = switch (device.kind) {
        DeviceKind.computer ||
        DeviceKind.cardReader ||
        DeviceKind.gateRelease => at.dx - pin,
        DeviceKind.badgeTerminal => at.dx - child.width + pin,
        _ => at.dx - child.width / 2,
      };
      positionChild(
        device.id,
        Offset(
          left.clamp(0, math.max(0, size.width - child.width)),
          (device.kind == DeviceKind.gateRelease
                  ? at.dy + 0.3 * scale
                  : at.dy - child.height / 2)
              .clamp(0, size.height - child.height),
        ),
      );
    }
  }

  @override
  bool shouldRelayout(_DeviceLayout old) =>
      old.scale != scale || !listEquals(old.devices, devices);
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
            entry(Icons.more_horiz, Sign.bright, 'Way out'),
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

/// Where each room's name goes, clear of its furniture and devices.
const _labels = {
  RoomId.foyer: Offset(2.3, 10.6),
  RoomId.library: Offset(2.6, 1.9),
  RoomId.lab: Offset(15.5, 1.1),
  RoomId.cafeteria: Offset(10.5, -10.3),
  RoomId.yard: Offset(-2.9, -15.4),
};

class _BuildingPainter extends CustomPainter {
  _BuildingPainter({
    required this.scale,
    required this.openDoors,
    required this.focus,
    required this.smoke,
  });

  final double scale;
  final Set<DoorId> openDoors;
  final RoomId? focus;
  final Map<RoomId, double> smoke;

  static const _smokeColor = Color(0xFFA9B4AE);

  Rect _box(Rect2 r) => Rect.fromPoints(
    _at(r.minX, r.minZ, scale),
    _at(r.maxX, r.maxZ, scale),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint();
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final room in rooms) {
      final area = _box(room.bounds);
      fill.color = room.id == focus ? Sign.raised : Sign.night;
      canvas.drawRect(area, fill);
    }
    for (final item in furniture) {
      final area = _box(item.bounds);
      final soft =
          item.kind == FurnitureKind.planter || item.kind == FurnitureKind.chair
          ? Radius.circular(area.shortestSide / 3)
          : const Radius.circular(1.5);
      final shape = RRect.fromRectAndRadius(area, soft);
      canvas
        ..drawRRect(shape, fill..color = const Color(0xFF1E3A2D))
        ..drawRRect(shape, outline..color = Sign.line);
    }
    for (final room in rooms) {
      final thickness = smoke[room.id] ?? 0;
      if (thickness > 0.02) _drawSmoke(canvas, room, thickness);
    }

    fill.color = Sign.pale;
    for (final wall in walls) {
      canvas.drawRect(_box(wall), fill);
    }
    fill.color = Sign.green;
    for (final low in [...yardWalls, ...fences]) {
      canvas.drawRect(_box(low), fill);
    }
    _drawAssemblyPoint(canvas);
    for (final door in doors) {
      _drawDoor(canvas, door, open: openDoors.contains(door.id));
    }
    for (final room in rooms) {
      _drawLabel(canvas, room.id);
    }
  }

  /// Puffs that always sit in the same places, so only their thickness moves.
  void _drawSmoke(Canvas canvas, Room room, double thickness) {
    final area = _box(room.bounds);
    canvas
      ..save()
      ..clipRect(area)
      ..drawRect(
        area,
        Paint()..color = _smokeColor.withValues(alpha: thickness * 0.3),
      );
    final random = math.Random(room.id.index);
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
    final center = _at(door.x, door.z, scale);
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
    final center = _at(assemblyX, assemblyZ, scale);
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

  void _drawLabel(Canvas canvas, RoomId room) {
    final thickness = smoke[room] ?? 0;
    final painter = TextPainter(
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      text: TextSpan(
        // The fence leaves too little width for the yard's name in one line.
        text: room == RoomId.yard
            ? room.label.replaceFirst(' ', '\n')
            : room.label,
        style: strong(
          math.max(12, 0.95 * scale),
          room == focus ? Sign.bright : Sign.pale,
        ),
        children: [
          if (thickness > 0.02)
            TextSpan(
              text: '\nSmoke ${(thickness * 100).round()}%',
              style: strong(math.max(11, 0.74 * scale)),
            ),
        ],
      ),
    )..layout();
    final center = _at(_labels[room]!.dx, _labels[room]!.dy, scale);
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
      old.focus != focus ||
      !setEquals(old.openDoors, openDoors) ||
      !mapEquals(old.smoke, smoke);
}

class _PersonPainter extends CustomPainter {
  _PersonPainter(this.scale, this.pose, this.wayOut);

  final double scale;
  final Pose pose;
  final List<Offset> wayOut;

  @override
  void paint(Canvas canvas, Size size) {
    final here = _at(pose.x, pose.z, scale);
    if (wayOut.isNotEmpty) {
      _drawWayOut(canvas, [
        here,
        for (final corner in wayOut) _at(corner.dx, corner.dy, scale),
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

  void _drawWayOut(Canvas canvas, List<Offset> points) {
    final paint = Paint()
      ..color = Sign.bright.withValues(alpha: 0.75)
      ..strokeWidth = math.max(2, 0.16 * scale)
      ..strokeCap = StrokeCap.round;
    final dash = 0.5 * scale;
    // Starts beside the marker, not under it.
    var next = 1.3 * scale;
    for (var i = 1; i < points.length; i++) {
      final leg = points[i] - points[i - 1];
      final length = leg.distance;
      if (length == 0) continue;
      final way = leg / length;
      while (next < length) {
        canvas.drawLine(
          points[i - 1] + way * next,
          points[i - 1] + way * math.min(next + dash, length),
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
