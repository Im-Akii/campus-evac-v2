import 'dart:js_interop';
import 'dart:math';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'sound.dart';
import 'voice.dart';

final web.AudioContext _audio = web.AudioContext();

final web.AudioBuffer _noise = _makeNoise();

/// Sounds are made on the spot, so there are no audio files to load.
void play(Cue cue) {
  // Browsers keep sound off until the player has clicked something.
  if (_audio.state == 'suspended') _audio.resume().toDart.ignore();
  switch (cue) {
    case Cue.step:
      _thud(volume: 0.08 + Random().nextDouble() * 0.04);
    case Cue.press:
      _tone(620, 700, length: 0.06, volume: 0.05);
    case Cue.scan:
      _tone(980, 980, length: 0.09, volume: 0.07, shape: 'sine');
      _tone(1310, 1310, after: 0.1, length: 0.12, volume: 0.07, shape: 'sine');
    case Cue.mark:
      _tone(880, 1175, length: 0.16, volume: 0.07, shape: 'sine');
    case Cue.message:
      _tone(740, 988, length: 0.09, volume: 0.07, shape: 'sine');
      _tone(988, 988, after: 0.1, length: 0.16, volume: 0.07, shape: 'sine');
    case Cue.yourTurn:
      _tone(660, 660, length: 0.1, volume: 0.07, shape: 'sine');
      _tone(660, 660, after: 0.16, length: 0.14, volume: 0.07, shape: 'sine');
    case Cue.secured:
      _tone(587, 587, length: 0.16, volume: 0.1);
      _tone(880, 880, after: 0.13, length: 0.34, volume: 0.1);
    case Cue.wrong:
      _tone(170, 95, length: 0.45, volume: 0.12, shape: 'sawtooth');
      _thud(volume: 0.4);
    case Cue.isolated:
      // A machine that winds down.
      _tone(520, 60, length: 0.7, volume: 0.09, shape: 'sawtooth');
      _thud(volume: 0.3);
    case Cue.revoked:
      for (var i = 0; i < 3; i++) {
        _tone(740 - i * 150, 700 - i * 150, after: i * 0.09, length: 0.08);
      }
    case Cue.gate:
      _thud(volume: 0.6);
      _tone(196, 294, length: 0.6, volume: 0.09);
    case Cue.alarm:
      // Three soft swells, then quiet again, so the players can talk.
      for (var i = 0; i < 3; i++) {
        _tone(
          480,
          640,
          after: i * 0.62,
          length: 0.55,
          volume: 0.045,
          shape: 'sine',
        );
      }
    case Cue.lowAir:
      _tone(330, 300, length: 0.18, volume: 0.09, shape: 'sine');
      _tone(330, 300, after: 0.26, length: 0.18, volume: 0.09, shape: 'sine');
    case Cue.tick:
      _tone(1150, 1100, length: 0.05, volume: 0.06);
    case Cue.escaped:
      for (final (i, note) in const [523.0, 659.0, 784.0, 1047.0].indexed) {
        _tone(note, note, after: i * 0.13, length: i == 3 ? 0.9 : 0.22);
      }
    case Cue.failed:
      for (final (i, note) in const [392.0, 330.0, 262.0].indexed) {
        _tone(note, note * 0.97, after: i * 0.24, length: 0.5);
      }
  }
}

final Map<Voice, web.AudioBuffer> _recordings = {};
web.AudioBufferSourceNode? _speech;

Future<void> loadVoice(Voice voice, ByteData recording) async {
  final bytes = Uint8List.sublistView(recording);
  // A copy, because the browser takes what it decodes away.
  final copy = Uint8List.fromList(bytes).buffer.toJS;
  _recordings[voice] = await _audio.decodeAudioData(copy).toDart;
}

/// Plays one line out of the recording of [voice].
void speak(Voice voice, double start, double length) {
  final recording = _recordings[voice];
  if (recording == null) return;
  if (_audio.state == 'suspended') _audio.resume().toDart.ignore();
  hush();
  final source = _audio.createBufferSource()..buffer = recording;
  switch (voice) {
    case Voice.school:
      // Two tones, and then small loudspeakers in a long corridor.
      _tone(784, 784, length: 0.22, volume: 0.05, shape: 'sine');
      _tone(587, 587, after: 0.2, length: 0.3, volume: 0.05, shape: 'sine');
      final low = _audio.createBiquadFilter()..type = 'highpass';
      low.frequency.value = 380;
      final high = _audio.createBiquadFilter()..type = 'lowpass';
      high.frequency.value = 3600;
      final echo = _audio.createDelay()..delayTime.value = 0.13;
      final faint = _audio.createGain()..gain.value = 0.28;
      source.connect(low);
      low.connect(high);
      high.connect(_audio.destination);
      high.connect(echo);
      echo.connect(faint);
      faint.connect(_audio.destination);
    case Voice.hacker:
      // Close to the ear, and a little too deep.
      source.playbackRate.value = _hackerPace;
      source.connect(_audio.destination);
  }
  source.start(
    _audio.currentTime + (voice == Voice.school ? 0.45 : 0),
    start,
    length,
  );
  _speech = source;
}

const _hackerPace = 0.93;

void hush() {
  try {
    _speech?.stop();
  } catch (_) {
    // It was over already.
  }
  _speech = null;
}

void _tone(
  double from,
  double to, {
  double after = 0,
  required double length,
  double volume = 0.12,
  String shape = 'triangle',
}) {
  final start = _audio.currentTime + after;
  final end = start + length;
  final gain = _audio.createGain();
  gain.gain
    ..setValueAtTime(0.0001, start)
    ..exponentialRampToValueAtTime(volume, start + 0.012)
    ..exponentialRampToValueAtTime(0.0001, end);
  gain.connect(_audio.destination);
  final source = _audio.createOscillator()..type = shape;
  source.frequency
    ..setValueAtTime(from, start)
    ..exponentialRampToValueAtTime(to, end);
  source
    ..connect(gain)
    ..start(start)
    ..stop(end);
}

void _thud({required double volume}) {
  final start = _audio.currentTime;
  final filter = _audio.createBiquadFilter()..type = 'lowpass';
  filter.frequency.value = 340 + Random().nextDouble() * 160;
  final gain = _audio.createGain();
  gain.gain
    ..setValueAtTime(volume, start)
    ..exponentialRampToValueAtTime(0.0001, start + 0.12);
  final source = _audio.createBufferSource()..buffer = _noise;
  source.connect(filter);
  filter.connect(gain);
  gain.connect(_audio.destination);
  source.start(start);
}

web.AudioBuffer _makeNoise() {
  final random = Random(1);
  final samples = Float32List((_audio.sampleRate * 0.12).round());
  for (var i = 0; i < samples.length; i++) {
    samples[i] = random.nextDouble() * 2 - 1;
  }
  return _audio.createBuffer(1, samples.length, _audio.sampleRate)
    ..copyToChannel(samples.toJS, 0);
}
