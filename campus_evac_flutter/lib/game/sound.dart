import 'package:flutter/foundation.dart';

import 'sound_stub.dart'
    if (dart.library.js_interop) 'sound_web.dart'
    as speaker;

/// Everything the game can sound like.
enum Cue { step, right, wrong, tick, escaped, failed }

/// Whether this player wants sound.
final ValueNotifier<bool> soundOn = ValueNotifier(true);

void playCue(Cue cue) {
  if (soundOn.value) speaker.play(cue);
}
