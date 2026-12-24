import 'package:flutter/widgets.dart';

/// Below this height a view has space for little more than one line of text
/// above and below what matters, like a phone on its side.
const double lowHeight = 500;

bool isLow(Size size) => size.height < lowHeight;

/// Draws the app smaller on a phone. The sizes in this app are made for a
/// laptop, and on a phone that leaves too little space around everything.
///
/// Everything inside sees a screen that is a bit larger than the real one, and
/// the result is shrunk to fit. That way letters, buttons and gaps keep their
/// proportions, and no screen needs a second set of sizes.
class PhoneSize extends StatelessWidget {
  const PhoneSize({super.key, required this.child});

  final Widget child;

  /// How wide the short side of a phone looks to the app.
  static const _shortSide = 490.0;

  /// On the smallest phones, letters would get too small to read.
  static const _smallest = 0.74;

  /// How much smaller things are on a screen of this [size].
  static double scaleFor(Size size) =>
      size.isEmpty ? 1 : (size.shortestSide / _shortSide).clamp(_smallest, 1.0);

  @override
  Widget build(BuildContext context) {
    final real = MediaQuery.of(context);
    final scale = scaleFor(real.size);
    // The same widgets either way, so nothing is lost when a window changes.
    return FittedBox(
      fit: BoxFit.fill,
      child: SizedBox.fromSize(
        size: real.size / scale,
        child: MediaQuery(
          data: real.copyWith(
            size: real.size / scale,
            devicePixelRatio: real.devicePixelRatio * scale,
            padding: real.padding / scale,
            viewPadding: real.viewPadding / scale,
            viewInsets: real.viewInsets / scale,
            // Somebody who asked for larger letters still gets them, as far as
            // there is space.
            textScaler: scale == 1
                ? real.textScaler
                : real.textScaler.clamp(maxScaleFactor: 1.2),
          ),
          child: child,
        ),
      ),
    );
  }
}
