import 'dart:typed_data';

import 'sound.dart';
import 'voice.dart';

/// Only the web build has sound.
void play(Cue cue) {}

Future<void> loadVoice(Voice voice, ByteData recording) async {}

void speak(Voice voice, double start, double length) {}

void hush() {}
