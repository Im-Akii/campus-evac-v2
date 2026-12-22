import 'package:google_fonts/google_fonts.dart';

import 'material.dart';

/// The greens of an emergency exit sign at night, with amber for warnings and
/// red for danger. A colour never says anything alone: there is always a word
/// or an icon with it.
abstract final class Sign {
  static const night = Color(0xFF0C1713);
  static const panel = Color(0xFF14251D);
  static const raised = Color(0xFF182D23);
  static const line = Color(0xFF2F5341);
  static const green = Color(0xFF27865D);
  static const bright = Color(0xFF70DCA2);
  static const pale = Color(0xFFC8F4D9);
  static const text = Color(0xFFE0F3E6);
  static const muted = Color(0xFF82928A);
  static const red = Color(0xFFDE6A60);
  static const amber = Color(0xFFD99A35);

  /// A lit screen or a printed card, and what is written on it.
  static const paper = Color(0xFFF1FAF4);
  static const ink = Color(0xFF10261C);
  static const faded = Color(0xFF4A6357);
}

/// Digits that keep their width, so timers and tables do not jitter.
const List<FontFeature> steadyDigits = [FontFeature.tabularFigures()];

extension SignText on TextStyle {
  /// This style in the font file made for its weight. Without it the browser
  /// fakes bold by smearing the regular letters.
  TextStyle get sign => GoogleFonts.overpass(textStyle: this);
}

/// Overpass descends from the lettering on road signs. [strong] text is for
/// what matters, [plain] text for the rest.
TextStyle strong(double size, [Color color = Sign.text]) => TextStyle(
  fontSize: size,
  fontWeight: FontWeight.w700,
  color: color,
  height: 1.25,
  fontFeatures: steadyDigits,
).sign;

TextStyle plain(double size, [Color color = Sign.text]) => TextStyle(
  fontSize: size,
  color: color,
  height: 1.35,
  fontFeatures: steadyDigits,
).sign;

ThemeData buildTheme() {
  final base = ThemeData(
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: Sign.green,
      onPrimary: Colors.white,
      secondary: Sign.bright,
      onSecondary: Sign.night,
      surface: Sign.panel,
      onSurface: Sign.text,
      error: Sign.red,
      onError: Sign.night,
      outline: Sign.line,
    ),
    scaffoldBackgroundColor: Sign.night,
  );
  final text = GoogleFonts.overpassTextTheme(
    base.textTheme,
  ).apply(bodyColor: Sign.text, displayColor: Sign.text);
  const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(6)),
  );
  const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 16);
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
        backgroundColor: Sign.green,
        foregroundColor: Colors.white,
        disabledBackgroundColor: Sign.raised,
        disabledForegroundColor: Sign.muted,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: shape,
        padding: buttonPadding,
        textStyle: buttonText,
        foregroundColor: Sign.bright,
        side: const BorderSide(color: Sign.green, width: 1.5),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: shape,
        textStyle: buttonText,
        foregroundColor: Sign.bright,
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Sign.night,
      labelStyle: TextStyle(color: Sign.muted),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(6)),
        borderSide: BorderSide(color: Sign.green, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(6)),
        borderSide: BorderSide(color: Sign.bright, width: 2),
      ),
    ),
    focusColor: Sign.bright.withValues(alpha: 0.18),
  );
}

/// 5:42 for 342 seconds.
String clock(double seconds) {
  final whole = seconds.ceil();
  return '${whole ~/ 60}:${(whole % 60).toString().padLeft(2, '0')}';
}
