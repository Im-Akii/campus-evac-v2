import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';

/// Whether the player uses their fingers. A phone starts out that way, and
/// somebody whose laptop has a touch screen can change at any time. It decides
/// what the buttons say, and whether there is a pad to walk with.
final ValueNotifier<bool> usesTouch = ValueNotifier(
  defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS,
);

/// Keeps [usesTouch] up to date with each press on the screen.
void noticeTouch(PointerDownEvent event) => usesTouch.value =
    event.kind == PointerDeviceKind.touch ||
    event.kind == PointerDeviceKind.stylus;

/// A button's name with the [key] that does the same, if there are keys.
String withKey(String name, String key) =>
    usesTouch.value ? name : '$name ($key)';
