import 'dart:math' as math;

import 'package:campus_evac_shared/campus_evac_shared.dart';

import 'material.dart';
import 'theme.dart';

/// The campus as the kind of evacuation plan that hangs on a wall, except that
/// the smoke and the "you are here" marker are live.
class FloorPlan extends StatelessWidget {
  const FloorPlan({
    super.key,
    required this.smokeByRoom,
    required this.openDoors,
    required this.evacueeX,
    required this.evacueeZ,
    required this.evacueeYaw,
    this.puzzleRoom,
    this.route = const [],
  });

  final Map<RoomId, double> smokeByRoom;
  final Set<DoorId> openDoors;
  final double evacueeX;
  final double evacueeZ;
  final double evacueeYaw;
  final RoomId? puzzleRoom;

  /// An optional escape route to draw, as floor positions.
  final List<Offset> route;

  static const double _minX = -8;
  static const double _maxX = 20;
  static const double _minZ = -19;
  static const double _maxZ = 15;

  @override
  Widget build(BuildContext context) => Semantics(
    label:
        'Floor plan. The evacuee is in the '
        '${roomAt(evacueeX, evacueeZ)?.label ?? 'doorway'}.',
    image: true,
    child: AspectRatio(
      aspectRatio: (_maxX - _minX) / (_maxZ - _minZ),
      child: CustomPaint(
        painter: _FloorPlanPainter(this, Theme.of(context).textTheme),
      ),
    ),
  );
}

class _FloorPlanPainter extends CustomPainter {
  _FloorPlanPainter(this.plan, this.text);

  final FloorPlan plan;
  final TextTheme text;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / (FloorPlan._maxX - FloorPlan._minX);
    Offset at(double x, double z) => Offset(
      (x - FloorPlan._minX) * scale,
      (z - FloorPlan._minZ) * scale,
    );
    Rect box(Rect2 r) =>
        Rect.fromPoints(at(r.minX, r.minZ), at(r.maxX, r.maxZ));
    final fill = Paint();

    for (final room in rooms) {
      final area = box(room.bounds);
      fill.color = room.id == RoomId.yard
          ? const Color(0xFFCFE8B8)
          : Sign.board;
      canvas.drawRect(area, fill);
      // Under the smoke, and faint, so labels stay readable on top.
      fill.color = Sign.line.withValues(alpha: 0.55);
      for (final item in furniture) {
        if (roomAt(item.bounds.centerX, item.bounds.centerZ) == room.id) {
          canvas.drawRect(box(item.bounds), fill);
        }
      }
      final smoke = plan.smokeByRoom[room.id] ?? 0;
      if (smoke > 0) {
        fill.color = const Color(0xFF4A4F4C).withValues(alpha: smoke * 0.72);
        canvas.drawRect(area, fill);
      }
    }

    fill.color = Sign.ink;
    for (final wall in walls) {
      canvas.drawRect(box(wall), fill);
    }

    for (final door in doors) {
      final open = plan.openDoors.contains(door.id);
      final center = at(door.x, door.z);
      final half = doorWidth / 2 * scale;
      final along = door.alongX ? Offset(half, 0) : Offset(0, half);
      canvas.drawLine(
        center - along,
        center + along,
        Paint()
          ..color = open ? Sign.green : Sign.red
          ..strokeWidth = (open ? 0.16 : 0.5) * scale,
      );
    }

    if (plan.route.length > 1) {
      final path = Path();
      for (final (i, point) in plan.route.indexed) {
        final p = at(point.dx, point.dy);
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = Sign.green
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 0.34 * scale,
      );
    }

    final assembly = at(assemblyX, assemblyZ);
    canvas.drawCircle(
      assembly,
      assemblyRadius * scale,
      Paint()..color = Sign.green,
    );
    _drawAssemblyArrows(canvas, assembly, assemblyRadius * scale);

    final target = plan.puzzleRoom == null
        ? null
        : terminalIn(plan.puzzleRoom!);
    if (target != null) {
      final p = at(target.x, target.z);
      canvas
        ..drawCircle(p, 0.75 * scale, Paint()..color = Sign.yellow)
        ..drawCircle(
          p,
          0.75 * scale,
          Paint()
            ..color = Sign.ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.14 * scale,
        );
    }

    for (final room in rooms) {
      final smoke = plan.smokeByRoom[room.id] ?? 0;
      _drawLabel(
        canvas,
        box(room.bounds),
        room.id.label,
        smoke > 0.03 ? 'Smoke ${(smoke * 100).round()}%' : null,
        smoke > 0.5 ? Colors.white : Sign.ink,
        scale,
      );
    }

    _drawEvacuee(canvas, at(plan.evacueeX, plan.evacueeZ), scale);
  }

  /// Four arrows pointing inward, as on a real assembly point sign.
  void _drawAssemblyArrows(Canvas canvas, Offset center, double radius) {
    final paint = Paint()..color = Colors.white;
    for (var i = 0; i < 4; i++) {
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(math.pi / 4 + i * math.pi / 2);
      final path = Path()
        ..moveTo(radius * 0.2, 0)
        ..lineTo(radius * 0.52, -radius * 0.22)
        ..lineTo(radius * 0.52, -radius * 0.08)
        ..lineTo(radius * 0.8, -radius * 0.08)
        ..lineTo(radius * 0.8, radius * 0.08)
        ..lineTo(radius * 0.52, radius * 0.08)
        ..lineTo(radius * 0.52, radius * 0.22)
        ..close();
      canvas
        ..drawPath(path, paint)
        ..restore();
    }
  }

  void _drawLabel(
    Canvas canvas,
    Rect area,
    String name,
    String? detail,
    Color color,
    double scale,
  ) {
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: name,
        style: text.titleMedium!
            .copyWith(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: math.max(11, 0.95 * scale),
              height: 1.15,
            )
            .sign,
        children: [
          if (detail != null)
            TextSpan(
              text: '\n$detail',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: math.max(10, 0.75 * scale),
              ),
            ),
        ],
      ),
    )..layout(maxWidth: area.width - scale);
    painter
      ..paint(canvas, area.topLeft + Offset(0.6 * scale, 0.55 * scale))
      ..dispose();
  }

  void _drawEvacuee(Canvas canvas, Offset center, double scale) {
    final size = math.max(8.0, 0.62 * scale);
    canvas
      ..drawCircle(center, size * 1.45, Paint()..color = Sign.ink)
      ..drawCircle(center, size * 1.25, Paint()..color = Colors.white)
      ..drawCircle(center, size, Paint()..color = Sign.red)
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(plan.evacueeYaw)
      ..drawPath(
        Path()
          ..moveTo(0, -size * 2.2)
          ..lineTo(size * 0.75, -size * 1.3)
          ..lineTo(-size * 0.75, -size * 1.3)
          ..close(),
        Paint()..color = Sign.red,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_FloorPlanPainter old) => old.plan != plan;
}
