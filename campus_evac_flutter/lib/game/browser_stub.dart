/// See browser_web.dart.
class HeldMouse {
  HeldMouse({
    required void Function(double dx, double dy) onMove,
    required void Function() onPress,
    required void Function() onTaken,
    required void Function() onLost,
  });

  bool get isHeld => false;
  void take() {}
  void release() {}
  void dispose() {}
}

bool get canFillScreen => false;
void toggleFullScreen() {}
void keepScreenOn(bool on) {}
Future<bool> shareLink(String link) async => false;
