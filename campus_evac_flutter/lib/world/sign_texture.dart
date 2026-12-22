import 'dart:ui' as ui;

import 'package:flutter_scene/scene.dart';
import 'package:google_fonts/google_fonts.dart';

import '../ui/material.dart';
import '../ui/theme.dart';

/// Paints a board with lettering, for use on a sign or screen in the 3D scene.
/// [aspect] is the board's width divided by its height.
Future<Texture2D> paintSign(
  String heading, {
  String? detail,
  required double aspect,
  required Color board,
  required Color ink,
}) async {
  const height = 256.0;
  final size = Size((height * aspect).roundToDouble(), height);
  TextStyle style(double fontSize, FontWeight weight) => TextStyle(
    fontSize: fontSize,
    fontWeight: weight,
    height: 1.15,
    color: ink,
  ).sign;
  final big = style(detail == null ? 128 : 58, FontWeight.w800);
  final small = style(32, FontWeight.w700);
  try {
    await GoogleFonts.pendingFonts([
      big,
      small,
    ]).timeout(const Duration(seconds: 4));
  } catch (_) {
    // The lettering still reads in the browser's own font.
  }

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..drawRect(Offset.zero & size, Paint()..color = board);
  final painter = TextPainter(
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
    text: TextSpan(
      text: heading,
      style: big,
      children: [
        if (detail != null) TextSpan(text: '\n$detail', style: small),
      ],
    ),
  )..layout();
  // Long words shrink to fit the board.
  final fit = ((size.width - 32) / painter.width).clamp(0.0, 1.0);
  canvas
    ..translate(size.width / 2, size.height / 2)
    ..scale(fit)
    ..translate(-painter.width / 2, -painter.height / 2);
  painter.paint(canvas, Offset.zero);
  painter.dispose();
  final picture = recorder.endRecording();
  final image = await picture.toImage(size.width.toInt(), size.height.toInt());
  picture.dispose();
  try {
    return await Texture2D.fromImage(image);
  } finally {
    image.dispose();
  }
}
