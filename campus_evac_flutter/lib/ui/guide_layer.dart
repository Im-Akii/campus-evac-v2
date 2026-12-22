import 'dart:math' as math;

import 'package:flutter_scene/scene.dart' show PerspectiveCamera;
import 'package:vector_math/vector_math.dart' as vm;

import 'material.dart';
import 'theme.dart';

/// Something to point at in the 3D view. The warden's marks are amber with a
/// pin, the way to go is green with an arrow.
class GuideMarker {
  const GuideMarker(this.label, this.at, this.distance, {required this.mark});

  final String label;
  final vm.Vector3 at;
  final double distance;
  final bool mark;
}

/// What the markers and the crosshair look like in this frame.
class GuideFrame {
  const GuideFrame(this.camera, this.markers, {required this.aiming});

  final PerspectiveCamera camera;
  final List<GuideMarker> markers;

  /// Whether the crosshair is on something the evacuee can use.
  final bool aiming;
}

/// Where [camera] sees a spot in the campus. [right] and [up] are distances from
/// the middle of the view, where one is half the view's height.
({double ahead, double right, double up}) seenBy(
  PerspectiveCamera camera,
  vm.Vector3 spot,
) {
  final forward = (camera.target - camera.position)..normalize();
  final right = forward.cross(vm.Vector3(0, 1, 0))..normalize();
  final up = right.cross(forward);
  final to = spot - camera.position;
  final ahead = to.dot(forward);
  final half = math.max(0.2, ahead) * math.tan(camera.fovRadiansY / 2);
  return (ahead: ahead, right: to.dot(right) / half, up: to.dot(up) / half);
}

/// Draws the markers over the 3D view. It repaints with every frame without
/// rebuilding any widgets.
class GuidePainter extends CustomPainter {
  GuidePainter(this.frame, {required this.edges}) : super(repaint: frame);

  final ValueNotifier<GuideFrame?> frame;

  /// The height of the panels at the top and the bottom of the view.
  final ({double top, double bottom}) edges;

  /// Laid out labels, kept because they rarely change from frame to frame.
  final Map<String, TextPainter> _labels = {};

  static const _side = 74.0;

  @override
  void paint(Canvas canvas, Size size) {
    final now = frame.value;
    if (now == null || size.shortestSide < 200) return;
    _crosshair(canvas, size.center(Offset.zero), now.aiming);
    if (_labels.length > 60) {
      for (final label in _labels.values) {
        label.dispose();
      }
      _labels.clear();
    }
    // The nearest one keeps its place when two of them meet.
    final taken = <Rect>[];
    for (final marker
        in now.markers.toList()
          ..sort((a, b) => a.distance.compareTo(b.distance))) {
      _marker(canvas, size, now.camera, marker, taken);
    }
  }

  void _crosshair(Canvas canvas, Offset center, bool aiming) {
    final paint = Paint()
      ..color = aiming ? Sign.bright : Colors.white.withValues(alpha: 0.75)
      ..strokeWidth = 2;
    for (final way in const [
      Offset(1, 0),
      Offset(-1, 0),
      Offset(0, 1),
      Offset(0, -1),
    ]) {
      canvas.drawLine(
        center + way * (aiming ? 6 : 4),
        center + way * (aiming ? 13 : 10),
        paint,
      );
    }
  }

  void _marker(
    Canvas canvas,
    Size size,
    PerspectiveCamera camera,
    GuideMarker marker,
    List<Rect> taken,
  ) {
    final (:ahead, :right, :up) = seenBy(camera, marker.at);
    var x = (size.width + right * size.height) / 2;
    var y = (1 - up) * size.height / 2;
    var pointing = 0;
    // Out of view, it waits at the edge on the side to turn to.
    if (ahead <= 0.2 || x < _side || x > size.width - _side) {
      pointing = right < 0 ? -1 : 1;
      x = pointing < 0 ? _side : size.width - _side;
      y = ahead > 0.2 ? y : size.height * 0.45;
    }
    final top = edges.top + 16;
    y = y.clamp(top, math.max(top, size.height - edges.bottom - 106));

    final color = marker.mark ? Sign.amber : Sign.bright;
    final label = _label(
      '${marker.label}  ${marker.distance.round()} m',
      marker.mark ? Icons.place : Icons.directions_run,
      color,
    );
    final pill = Rect.fromCenter(
      center: Offset(x, y),
      width: label.width + 24,
      height: label.height + 12,
    );
    // Near the edge, the pill grows towards the middle of the view.
    var shifted = pill.translate(
      math.max(0, 12 - pill.left) - math.max(0, pill.right - size.width + 12),
      0,
    );
    // With its arrow, it goes below or above the ones that are there already.
    const arrowHeight = 22.0;
    for (final other in taken) {
      final here =
          shifted.top < other.bottom &&
          other.top < shifted.bottom + arrowHeight &&
          shifted.left < other.right &&
          other.left < shifted.right;
      if (!here) continue;
      shifted = shifted.translate(
        0,
        pointing == 0
            ? other.top - arrowHeight - shifted.bottom
            : other.bottom - shifted.top + 4,
      );
    }
    taken.add(
      Rect.fromLTRB(
        shifted.left,
        shifted.top,
        shifted.right,
        shifted.bottom + arrowHeight,
      ),
    );
    final shape = RRect.fromRectAndRadius(shifted, const Radius.circular(7));
    canvas
      ..drawRRect(shape, Paint()..color = Sign.night.withValues(alpha: 0.85))
      ..drawRRect(
        shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = color,
      );
    label.paint(canvas, shifted.topLeft + const Offset(12, 7));

    final arrow = Path();
    if (pointing == 0) {
      arrow
        ..moveTo(x - 9, shifted.bottom + 5)
        ..lineTo(x + 9, shifted.bottom + 5)
        ..lineTo(x, shifted.bottom + 18);
    } else {
      final edge = pointing < 0 ? shifted.left : shifted.right;
      final middle = shifted.bottom + 13;
      final from = pointing < 0 ? edge + 22 : edge - 22;
      arrow
        ..moveTo(from, middle - 8)
        ..lineTo(from, middle + 8)
        ..lineTo(from + pointing * 14, middle);
    }
    canvas.drawPath(arrow..close(), Paint()..color = color);
  }

  TextPainter _label(String text, IconData icon, Color color) =>
      _labels.putIfAbsent(
        '$text$color',
        () => TextPainter(
          textDirection: TextDirection.ltr,
          text: TextSpan(
            children: [
              TextSpan(
                text: '${String.fromCharCode(icon.codePoint)} ',
                style: TextStyle(
                  fontFamily: icon.fontFamily,
                  package: icon.fontPackage,
                  fontSize: 17,
                  color: color,
                  height: 1,
                ),
              ),
              TextSpan(text: text, style: strong(15.5, color)),
            ],
          ),
        )..layout(),
      );

  @override
  bool shouldRepaint(GuidePainter old) =>
      old.frame != frame || old.edges != edges;
}
