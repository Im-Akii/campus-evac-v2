import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_scene/scene.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../ui/material.dart' hide Material;
import '../ui/theme.dart';

/// Everything with lettering or a picture on it, with its size in pixels.
enum SignArt {
  crest(224, 256),
  libraryName(448, 176),
  labName(448, 176),
  cafeteriaName(448, 176),
  exit(288, 104),
  locked(288, 104),
  exitAhead(288, 104),
  exitLeft(288, 104),
  exitRight(288, 104),
  toFoyer(288, 104),
  toLibrary(288, 104),
  toLab(288, 104),
  toCafeteria(288, 104),
  assembly(256, 256),
  pc1(256, 160),
  pc2(256, 160),
  pc3(256, 160),
  pc4(256, 160),
  isolated(256, 160),
  mail(256, 160),
  secured(256, 160),
  idle(256, 160),
  badge(176, 220),
  gate(176, 220),
  gateOpen(176, 220),
  readerLocked(112, 168),
  readerOpen(112, 168),
  directory(448, 312),
  menu(448, 112),
  lockdown(448, 112),
  reception(352, 88),
  server(112, 112),
  padlock(96, 96);

  const SignArt(this.width, this.height);
  final double width;
  final double height;
  double get aspect => width / height;

  static const computers = [pc1, pc2, pc3, pc4];
}

/// Holds all the signs in one picture, so that every sign in a room is drawn
/// in a single step.
class SignSheet {
  static const _width = 2048.0;
  static const _height = 1024.0;
  static const _gap = 8.0;

  /// Where each sign is in the picture.
  static final Map<SignArt, Rect> cells = _pack();

  /// Signs on a board of their own.
  final UnlitMaterial boards = UnlitMaterial()
    ..baseColorFactor = _linear(Sign.panel);

  /// Lettering straight on a wall.
  final UnlitMaterial decals = UnlitMaterial()
    ..alphaMode = AlphaMode.blend
    ..baseColorFactor = vm.Vector4(0, 0, 0, 0);

  static vm.Vector4 _linear(Color color) =>
      Rgba(color.r, color.g, color.b).toLinearRgba();

  static Map<SignArt, Rect> _pack() {
    final tallestFirst = [...SignArt.values]
      ..sort((a, b) => b.height.compareTo(a.height));
    final cells = <SignArt, Rect>{};
    var x = _gap;
    var y = _gap;
    var row = 0.0;
    for (final art in tallestFirst) {
      if (x + art.width + _gap > _width) {
        x = _gap;
        y += row + _gap;
        row = 0;
      }
      cells[art] = Rect.fromLTWH(x, y, art.width, art.height);
      x += art.width + _gap;
      row = math.max(row, art.height);
    }
    assert(y + row + _gap <= _height, 'The signs do not fit');
    return cells;
  }

  /// Letters the signs. They are plain dark boards until the font has loaded.
  Future<void> paint() async {
    try {
      await GoogleFonts.pendingFonts([
        for (final weight in const [FontWeight.w700, FontWeight.w800])
          TextStyle(fontWeight: weight).sign,
      ]).timeout(const Duration(seconds: 4));
    } catch (_) {
      // The lettering still reads in the browser's own font.
    }
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    for (final MapEntry(key: art, value: cell) in cells.entries) {
      canvas
        ..save()
        ..translate(cell.left, cell.top)
        ..clipRect(Offset.zero & cell.size);
      _SignPainter(canvas, cell.size).paint(art);
      canvas.restore();
    }
    final picture = recorder.endRecording();
    final image = await picture.toImage(_width.toInt(), _height.toInt());
    picture.dispose();
    try {
      final texture = await Texture2D.fromImage(image);
      for (final material in [boards, decals]) {
        material
          ..baseColorTexture = texture
          ..baseColorFactor = vm.Vector4(1, 1, 1, 1);
      }
    } finally {
      image.dispose();
    }
  }
}

/// Collects flat signs into one mesh.
class SignMesh {
  final List<double> _positions = [];
  final List<double> _texCoords = [];
  final List<double> _colors = [];
  final List<int> _indices = [];

  bool get isEmpty => _indices.isEmpty;

  /// Adds [art] at [center], facing along [normal] and [width] metres wide.
  void add(
    SignArt art,
    vm.Vector3 center,
    vm.Vector3 normal, {
    required double width,
    vm.Vector3? up,
    double light = 1,
  }) {
    // Slightly inside the edge, so that no neighbour shines through.
    final cell = SignSheet.cells[art]!.deflate(2);
    final upward = up ?? vm.Vector3(0, 1, 0);
    final right = upward.cross(normal)..scale(width / 2);
    final top = upward * (width / art.aspect / 2);
    final first = _positions.length ~/ 3;
    for (final (side, rise, u, v) in [
      (-1.0, -1.0, cell.left, cell.bottom),
      (1.0, -1.0, cell.right, cell.bottom),
      (1.0, 1.0, cell.right, cell.top),
      (-1.0, 1.0, cell.left, cell.top),
    ]) {
      final at = center + right * side + top * rise;
      _positions.addAll([at.x, at.y, at.z]);
      _texCoords.addAll([u / SignSheet._width, v / SignSheet._height]);
      _colors.addAll([light, light, light, 1]);
    }
    _indices.addAll([
      for (final corner in const [0, 1, 2, 0, 2, 3]) first + corner,
    ]);
  }

  Node build(UnlitMaterial material) => Node(
    mesh: Mesh(
      MeshGeometry.fromArrays(
        positions: Float32List.fromList(_positions),
        texCoords: Float32List.fromList(_texCoords),
        colors: Float32List.fromList(_colors),
        indices: _indices,
        retainCpuData: false,
      ),
      material,
    ),
  );
}

class _SignPainter {
  _SignPainter(this.canvas, this.size);
  final Canvas canvas;
  final Size size;

  static const _screen = Color(0xFF0E2A1D);
  static const _lit = Color(0xFF8FF0BB);
  static const _dangerBoard = Color(0xFF7E1D1A);
  static const _wallInk = Color(0xFF1F4A34);

  Rect get _all => Offset.zero & size;

  void paint(SignArt art) {
    switch (art) {
      case SignArt.crest:
        _crest();
      case SignArt.libraryName:
        _name(Icons.menu_book, 'University\nLibrary');
      case SignArt.labName:
        _name(Icons.school, 'University\nComputer Lab');
      case SignArt.cafeteriaName:
        _name(Icons.restaurant, 'University\nCafeteria');
      case SignArt.exit:
        _board(Sign.green, Icons.directions_run, 'Exit');
      case SignArt.locked:
        _board(_dangerBoard, Icons.lock, 'Locked');
      case SignArt.exitAhead:
        _arrow(Icons.arrow_upward);
      case SignArt.exitLeft:
        _arrow(Icons.arrow_back);
      case SignArt.exitRight:
        _arrow(Icons.arrow_forward);
      case SignArt.toFoyer:
        _board(Sign.raised, null, 'Foyer');
      case SignArt.toLibrary:
        _board(Sign.raised, null, 'Library');
      case SignArt.toLab:
        _board(Sign.raised, null, 'Computer Lab');
      case SignArt.toCafeteria:
        _board(Sign.raised, null, 'Cafeteria');
      case SignArt.assembly:
        _assembly();
      case SignArt.pc1 || SignArt.pc2 || SignArt.pc3 || SignArt.pc4:
        _monitor(null, 'PC-0${SignArt.computers.indexOf(art) + 1}');
      case SignArt.isolated:
        _monitor(Icons.link_off, 'Isolated', board: _dangerBoard);
      case SignArt.mail:
        _monitor(Icons.mail_outline, 'Mail terminal');
      case SignArt.secured:
        _monitor(Icons.verified_user_outlined, 'Secured');
      case SignArt.idle:
        _monitor(Icons.lock_outline, 'Signed out', ink: Sign.muted);
      case SignArt.badge:
        _panel(Icons.badge_outlined, 'Badge\nterminal');
      case SignArt.gate:
        _panel(Icons.meeting_room_outlined, 'Gate\nrelease');
      case SignArt.gateOpen:
        _panel(Icons.check_circle_outline, 'Gate\nopen');
      case SignArt.readerLocked:
        _reader(const Color(0xFFFF6A5C), Icons.contactless_outlined);
      case SignArt.readerOpen:
        _reader(_lit, Icons.check);
      case SignArt.directory:
        _directory();
      case SignArt.menu:
        _fill(Sign.panel);
        _text('Soup   Salad   Pasta   Fruit', _all.deflate(18), Sign.pale);
      case SignArt.lockdown:
        _board(_dangerBoard, Icons.lock, 'Lockdown: closed');
      case SignArt.reception:
        _board(Sign.raised, null, 'Reception');
      case SignArt.server:
        _fill(_screen);
        _icon(Icons.dns_outlined, _all.deflate(14), _lit);
      case SignArt.padlock:
        _icon(Icons.lock, _all, const Color(0xFFFFB9AF));
    }
  }

  void _fill(Color color) => canvas.drawRect(_all, Paint()..color = color);

  void _outline(Color color, {double inset = 5, double width = 4}) =>
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          _all.deflate(inset),
          const Radius.circular(6),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = color,
      );

  /// Text as large as fits in [area].
  void _text(
    String text,
    Rect area,
    Color color, {
    FontWeight weight = FontWeight.w800,
    TextAlign align = TextAlign.center,
  }) {
    final painter = TextPainter(
      textAlign: align,
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: 100,
          fontWeight: weight,
          height: 1.05,
          color: color,
        ).sign,
      ),
    )..layout();
    _fit(painter, area, align == TextAlign.left ? 0 : 0.5);
  }

  void _icon(IconData icon, Rect area, Color color) {
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: 100,
          height: 1,
          color: color,
        ),
      ),
    )..layout();
    _fit(painter, area, 0.5);
  }

  void _fit(TextPainter painter, Rect area, double across) {
    final scale = math.min(
      area.width / painter.width,
      area.height / painter.height,
    );
    canvas
      ..save()
      ..translate(
        area.left + (area.width - painter.width * scale) * across,
        area.top + (area.height - painter.height * scale) / 2,
      )
      ..scale(scale);
    painter
      ..paint(canvas, Offset.zero)
      ..dispose();
    canvas.restore();
  }

  void _board(Color board, IconData? icon, String text) {
    _fill(board);
    _outline(Sign.text.withValues(alpha: 0.75), width: 3);
    final inner = _all.deflate(18);
    if (icon == null) {
      _text(text, inner, Sign.text);
      return;
    }
    final square = inner.height;
    _icon(
      icon,
      Rect.fromLTWH(inner.left, inner.top, square, square),
      Colors.white,
    );
    _text(
      text,
      Rect.fromLTRB(
        inner.left + square + 10,
        inner.top,
        inner.right,
        inner.bottom,
      ),
      Colors.white,
    );
  }

  void _arrow(IconData arrow) {
    _fill(Sign.green);
    _outline(Sign.text.withValues(alpha: 0.75), width: 3);
    final half = size.width / 2;
    final icons = [Icons.directions_run, arrow];
    // The arrow is on the side it points to.
    for (final (i, icon)
        in (arrow == Icons.arrow_back ? icons.reversed : icons).indexed) {
      _icon(
        icon,
        Rect.fromLTWH(half * i, 0, half, size.height).deflate(12),
        Colors.white,
      );
    }
  }

  void _name(IconData icon, String text) {
    final square = size.height * 0.72;
    _icon(
      icon,
      Rect.fromLTWH(0, size.height * 0.08, square, square),
      _wallInk,
    );
    _text(
      text,
      Rect.fromLTRB(square + 16, 8, size.width - 4, size.height - 28),
      _wallInk,
      align: TextAlign.left,
    );
    canvas.drawRect(
      Rect.fromLTWH(square + 16, size.height - 16, size.width - square - 24, 6),
      Paint()..color = _wallInk,
    );
  }

  void _crest() {
    final w = size.width;
    final h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.1, h * 0.06)
        ..lineTo(w * 0.9, h * 0.06)
        ..lineTo(w * 0.9, h * 0.52)
        ..quadraticBezierTo(w * 0.88, h * 0.8, w / 2, h * 0.95)
        ..quadraticBezierTo(w * 0.12, h * 0.8, w * 0.1, h * 0.52)
        ..close(),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13
        ..strokeJoin = StrokeJoin.round
        ..color = _wallInk,
    );
    _icon(
      Icons.menu_book,
      Rect.fromCenter(
        center: Offset(w / 2, h * 0.44),
        width: w * 0.56,
        height: w * 0.56,
      ),
      _wallInk,
    );
  }

  void _assembly() {
    _fill(Sign.green);
    _outline(Sign.text, width: 5);
    final w = size.width;
    _icon(
      Icons.groups,
      Rect.fromCenter(center: _all.center, width: w * 0.5, height: w * 0.5),
      Colors.white,
    );
    for (final (x, y, icon) in const [
      (0.18, 0.18, Icons.south_east),
      (0.82, 0.18, Icons.south_west),
      (0.18, 0.82, Icons.north_east),
      (0.82, 0.82, Icons.north_west),
    ]) {
      _icon(
        icon,
        Rect.fromCenter(
          center: Offset(w * x, w * y),
          width: w * 0.24,
          height: w * 0.24,
        ),
        Colors.white,
      );
    }
  }

  void _monitor(
    IconData? icon,
    String text, {
    Color board = _screen,
    Color ink = _lit,
  }) {
    _fill(board);
    _outline(ink.withValues(alpha: 0.35), width: 3);
    final inner = _all.deflate(22);
    if (icon == null) {
      _text(text, inner, ink);
      return;
    }
    final split = inner.top + inner.height * 0.6;
    _icon(
      icon,
      Rect.fromLTRB(inner.left, inner.top, inner.right, split - 4),
      ink,
    );
    _text(
      text,
      Rect.fromLTRB(inner.left, split + 4, inner.right, inner.bottom),
      ink,
    );
  }

  void _panel(IconData icon, String text) {
    _fill(_screen);
    _outline(_lit.withValues(alpha: 0.4), width: 3);
    final inner = _all.deflate(18);
    _icon(
      icon,
      Rect.fromLTWH(inner.left, inner.top, inner.width, inner.height * 0.6),
      _lit,
    );
    _text(
      text,
      Rect.fromLTRB(
        inner.left,
        inner.top + inner.height * 0.64,
        inner.right,
        inner.bottom,
      ),
      _lit,
    );
  }

  void _reader(Color light, IconData icon) {
    _fill(const Color(0xFF101A16));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(14, 14, size.width - 28, 18),
        const Radius.circular(5),
      ),
      Paint()..color = light,
    );
    _icon(
      icon,
      Rect.fromLTWH(16, 52, size.width - 32, size.height - 68),
      light,
    );
  }

  /// A floor map for show. The real routes are on the evacuee's screen.
  void _directory() {
    _fill(Sign.raised);
    _outline(Sign.muted, width: 5);
    _text(
      'Campus directory',
      Rect.fromLTWH(24, 18, size.width - 48, 44),
      Sign.text,
    );
    Offset at(double x, double y) =>
        Offset(size.width * x, 66 + (size.height - 66) * y);
    final route = Paint()
      ..color = _lit
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final hub = at(0.5, 0.52);
    final room = Paint()..color = const Color(0xFF9CC4AE);
    for (final place in [
      at(0.2, 0.26),
      at(0.5, 0.18),
      at(0.8, 0.26),
      at(0.2, 0.76),
      at(0.8, 0.76),
    ]) {
      canvas
        ..drawLine(hub, place, route)
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: place, width: 86, height: 46),
            const Radius.circular(4),
          ),
          room,
        );
    }
    canvas.drawCircle(hub, 13, Paint()..color = _lit);
  }
}
