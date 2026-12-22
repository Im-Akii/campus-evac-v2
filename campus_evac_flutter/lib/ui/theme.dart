import 'package:google_fonts/google_fonts.dart';

import 'material.dart';

/// Colours from real emergency signs: exit green, the pale glow of
/// photoluminescent plan boards, fire-equipment red and warning yellow.
abstract final class Sign {
  static const green = Color(0xFF00794B);
  static const glow = Color(0xFFE4F3CF);
  static const board = Color(0xFFF6FBEE);
  static const ink = Color(0xFF12352B);
  static const quiet = Color(0xFF4D6B5F);
  static const line = Color(0xFFB4CDA6);
  static const red = Color(0xFFC1121F);
  static const yellow = Color(0xFFFFCB05);
  static const night = Color(0xFF16231F);
}

/// Digits that keep their width, so timers and tables do not jitter.
const List<FontFeature> steadyDigits = [FontFeature.tabularFigures()];

extension SignText on TextStyle {
  /// This style in the font file made for its weight. Without it the browser
  /// fakes bold by smearing the regular letters.
  TextStyle get sign => GoogleFonts.overpass(textStyle: this);
}

ThemeData buildTheme() {
  final base = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Sign.green,
      primary: Sign.green,
      onPrimary: Colors.white,
      surface: Sign.board,
      onSurface: Sign.ink,
      error: Sign.red,
    ),
    scaffoldBackgroundColor: Sign.glow,
  );
  // Overpass descends from the lettering on road signs.
  final text = GoogleFonts.overpassTextTheme(
    base.textTheme,
  ).apply(bodyColor: Sign.ink, displayColor: Sign.ink);
  const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(6)),
  );
  const buttonPadding = EdgeInsets.symmetric(horizontal: 22, vertical: 18);
  final buttonText = text.titleMedium!
      .copyWith(fontWeight: FontWeight.w700)
      .sign;
  return base.copyWith(
    textTheme: text,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: shape,
        padding: buttonPadding,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: shape,
        padding: buttonPadding,
        textStyle: buttonText,
        foregroundColor: Sign.green,
        side: const BorderSide(color: Sign.green, width: 2),
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Sign.board,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(6)),
        borderSide: BorderSide(color: Sign.green, width: 2),
      ),
    ),
  );
}

String clock(double seconds) {
  final whole = seconds.ceil();
  return '${whole ~/ 60}:${(whole % 60).toString().padLeft(2, '0')}';
}
