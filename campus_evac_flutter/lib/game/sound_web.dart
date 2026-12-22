import 'dart:js_interop';
import 'dart:math';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'sound.dart';

final web.AudioContext _audio = web.AudioContext();

final web.AudioBuffer _noise = _makeNoise();

/// Sounds are made on the spot, so there are no audio files to load.
void play(Cue cue) {
  // Browsers keep sound off until the player has clicked something.
  if (_audio.state == 'suspended') _audio.resume().toDart.ignore();
  switch (cue) {
    case Cue.step:
      _thud(volume: 0.10 + Random().nextDouble() * 0.05);
    case Cue.right:
      _tone(587, 587, length: 0.16);
      _tone(880, 880, after: 0.13, length: 0.34);
    case Cue.wrong:
      _tone(170, 95, length: 0.5, volume: 0.16, shape: 'sawtooth');
      _thud(volume: 0.5);
    case Cue.tick:
      _tone(1150, 1100, length: 0.05, volume: 0.07);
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
