import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'material.dart';

/// The light of a torch in the dark: clear in the middle of the view, and black
/// around it. A torch always points where the player looks, so its light never
/// moves on the screen, and it costs next to nothing to draw.
class TorchPainter extends CustomPainter {
  TorchPainter(this.darkness) : super(repaint: darkness);

  /// From 0, where nobody needs a torch, to 1.
  final ValueListenable<double> darkness;

  @override
  void paint(Canvas canvas, Size size) {
    final dark = darkness.value;
    if (dark < 0.02) return;
    const night = Color(0xFF020504);
    final radius = math.max(size.width, size.height) * 0.62;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          radius: radius / size.shortestSide,
          colors: [
            night.withValues(alpha: 0),
            night.withValues(alpha: 0.10 * dark),
            night.withValues(alpha: 0.62 * dark),
            night.withValues(alpha: 0.93 * dark),
          ],
          stops: const [0, 0.24, 0.52, 0.86],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(TorchPainter old) => old.darkness != darkness;
}
