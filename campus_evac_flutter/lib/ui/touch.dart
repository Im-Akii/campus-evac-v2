import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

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

/// Whether the keys go into a text field, so they must not move anything.
bool get isTyping =>
    FocusManager.instance.primaryFocus?.context
        ?.findAncestorStateOfType<EditableTextState>() !=
    null;

/// The place in a list that a number key stands for: 0 for the key 1. The keys
/// above the letters and those on the side both count. Null for other keys.
int? placeOf(KeyEvent event) {
  const keys = [
    (PhysicalKeyboardKey.digit1, PhysicalKeyboardKey.numpad1),
    (PhysicalKeyboardKey.digit2, PhysicalKeyboardKey.numpad2),
    (PhysicalKeyboardKey.digit3, PhysicalKeyboardKey.numpad3),
    (PhysicalKeyboardKey.digit4, PhysicalKeyboardKey.numpad4),
    (PhysicalKeyboardKey.digit5, PhysicalKeyboardKey.numpad5),
  ];
  final place = keys.indexWhere(
    (key) => event.physicalKey == key.$1 || event.physicalKey == key.$2,
  );
  return place < 0 ? null : place;
}
