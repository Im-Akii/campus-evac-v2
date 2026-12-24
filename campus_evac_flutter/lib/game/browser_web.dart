import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// The mouse while the game holds it: the arrow is hidden, and moving it looks
/// around. The browser gives it back when the player presses Escape.
class HeldMouse {
  HeldMouse({
    required void Function(double dx, double dy) onMove,
    required void Function() onPress,
    required this.onTaken,
    required this.onLost,
  }) {
    _listen('mousemove', (event) {
      if (!isHeld) return;
      final move = event as web.MouseEvent;
      // Browsers now and then report one absurd jump.
      double tame(num by) => by.toDouble().clamp(-250, 250);
      onMove(tame(move.movementX), tame(move.movementY));
    });
    _listen('mousedown', (event) {
      if (!isHeld) return;
      // The page would take the keyboard away from the game.
      event.preventDefault();
      if ((event as web.MouseEvent).button == 0) onPress();
    });
    _listen('pointerlockchange', (_) => _onChange());
    _listen('pointerlockerror', (_) {
      _asked = false;
      if (!isHeld) onLost();
    });
  }

  final void Function() onTaken;

  /// The player pressed Escape, or the browser said no. Not called when the
  /// game itself let go.
  final void Function() onLost;

  final List<void Function()> _stop = [];

  // The browser takes and lets go a moment after it was told to. Asking again
  // in between would undo what the player just did.
  bool _asked = false;
  bool _lettingGo = false;

  /// Whether to take it again once the browser has let go.
  bool _again = false;

  void _onChange() {
    if (isHeld) {
      _asked = false;
      return onTaken();
    }
    final ours = _lettingGo;
    final again = _again;
    _lettingGo = false;
    _again = false;
    if (!ours) {
      onLost();
    } else if (again) {
      take();
    }
  }

  void _listen(String type, void Function(web.Event event) handle) {
    final listener = handle.toJS;
    web.document.addEventListener(type, listener);
    _stop.add(() => web.document.removeEventListener(type, listener));
  }

  bool get isHeld => web.document.pointerLockElement != null;

  /// The browser may say no, for example right after Escape. Then the mouse
  /// stays free and the next click asks again.
  void take() {
    if (_lettingGo) {
      _again = true;
      return;
    }
    final body = web.document.body;
    if (isHeld || _asked || body == null) return;
    if (!_has(body, 'requestPointerLock')) return;
    _asked = true;
    // Older browsers answer with an event only, not with a promise.
    _ignore(body.callMethod<JSAny?>('requestPointerLock'.toJS));
  }

  void release() {
    _again = false;
    if (!isHeld || _lettingGo) return;
    _lettingGo = true;
    web.document.exitPointerLock();
  }

  void dispose() {
    release();
    for (final stop in _stop) {
      stop();
    }
  }
}

bool _has(JSObject object, String name) => object.has(name);

void _ignore(JSAny? answer) {
  if (answer.isA<JSPromise>()) (answer as JSPromise).toDart.ignore();
}

/// An iPhone cannot, for one.
bool get canFillScreen => web.document.fullscreenEnabled;

void toggleFullScreen() => _ignore(
  web.document.fullscreenElement == null
      ? web.document.documentElement?.requestFullscreen()
      : web.document.exitFullscreen(),
);

bool _keepOn = false;
bool _watching = false;
web.WakeLockSentinel? _light;

/// A phone that goes dark drops out of the game, and the warden can go a while
/// without touching theirs.
void keepScreenOn(bool on) {
  if (_keepOn == on) return;
  _keepOn = on;
  if (!_watching) {
    _watching = true;
    // The browser lets go whenever the page is out of sight.
    web.document.addEventListener(
      'visibilitychange',
      ((web.Event _) => _relight()).toJS,
    );
  }
  _relight();
}

void _relight() => unawaited(_updateLight());

Future<void> _updateLight() async {
  if (!_has(web.window.navigator, 'wakeLock')) return;
  try {
    if (!_keepOn) {
      final light = _light;
      _light = null;
      await light?.release().toDart;
    } else if (web.document.visibilityState == 'visible' &&
        (_light?.released ?? true)) {
      _light = await web.window.navigator.wakeLock.request('screen').toDart;
      if (!_keepOn) await _updateLight();
    }
  } catch (_) {
    // Not allowed, such as with a nearly empty battery.
  }
}

/// Opens the phone's own way to share. False if there is none.
Future<bool> shareLink(String link) async {
  final navigator = web.window.navigator;
  if (!_has(navigator, 'share')) return false;
  try {
    await navigator
        .share(web.ShareData(title: 'Campus Evac', url: link))
        .toDart;
  } catch (_) {
    // The player closed it again.
  }
  return true;
}
