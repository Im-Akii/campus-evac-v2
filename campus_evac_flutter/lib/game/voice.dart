import 'dart:async';
import 'dart:convert';

import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'read_view.dart';
import 'sound.dart';
import 'sound_stub.dart'
    if (dart.library.js_interop) 'sound_web.dart'
    as speaker;

/// Who can be heard. Each has one recording, with all of its lines in a row.
enum Voice { school, hacker }

/// Everything that is said out loud, in the order of the recordings. The words
/// are also in `assets/voices/README.md`, which says how to record them.
enum VoiceLine {
  lockdown(
    Voice.school,
    'Attention. The campus is in lockdown. All doors are locked.',
  ),
  blackout(
    Voice.school,
    'Power failure. The campus is in lockdown. Emergency lights are on.',
  ),
  smoke(
    Voice.school,
    'Warning. Smoke in the building. Stay low and keep moving.',
  ),
  frontDoors(Voice.school, 'The front doors are open. Leave the building.'),
  lowTime(Voice.school, 'One minute left. Get out now.'),
  badAir(Voice.school, 'Dangerous smoke. Move to clean air.'),
  escaped(Voice.school, 'Everyone is out. The lockdown is over.'),
  library(Voice.school, 'Library.', RoomId.library),
  lab(Voice.school, 'Computer Lab.', RoomId.lab),
  cafeteria(Voice.school, 'Cafeteria.', RoomId.cafeteria),
  yard(Voice.school, 'Courtyard.', RoomId.yard),
  staffRoom(Voice.school, 'Staff Room.', RoomId.staffRoom),
  broadcast(Voice.school, 'Broadcast Room.', RoomId.broadcast),
  serverRoom(Voice.school, 'Server Room.', RoomId.serverRoom),
  gym(Voice.school, 'Gym.', RoomId.gym),
  field(Voice.school, 'Sports Field.', RoomId.field),
  hello(Voice.hacker, 'You opened one door. I own all the others.'),
  gate(Voice.hacker, 'Going somewhere?'),
  fooled(Voice.hacker, 'You believed me. How sweet.'),
  beaten(Voice.hacker, 'No. No! That account was mine!');

  const VoiceLine(this.voice, this.words, [this.room]);

  final Voice voice;
  final String words;

  /// The room that this line names, the first time somebody walks in.
  final RoomId? room;
}

/// Decides what is said when something changes in the game. The school speakers
/// are inside, where only the evacuee is. The hacker talks to both.
class VoiceGuide {
  VoiceGuide({required this.roles, required this.say});

  /// The seats at this screen: one, or both when somebody plays alone.
  final Set<PlayerRole> Function() roles;

  /// Says a line, or returns false if there is no room for it now.
  final bool Function(VoiceLine line) say;

  final Set<RoomId> _named = {};
  GameView? _last;

  void follow(GameView now) {
    final before = _last;
    _last = now;
    if (now.phase == GamePhase.lobby) return _named.clear();
    if (before == null) {
      // Back in a running game, in a room they know.
      _named.add(now.evacueeRoom);
      return;
    }
    if (now.level.hasHacker) _hacker(before, now);
    if (roles().contains(PlayerRole.evacuee)) _school(before, now);
  }

  void _hacker(GameView before, GameView now) {
    if (!now.isPlaying) return;
    final notice = now.notice;
    if (now.clockRunning && !before.clockRunning) say(VoiceLine.hello);
    if (before.isOpen(DoorId.fieldGate) && !now.isOpen(DoorId.fieldGate)) {
      say(VoiceLine.gate);
    }
    if (notice != null &&
        notice.id != before.notice?.id &&
        notice.title == fakeMessageTitle) {
      say(VoiceLine.fooled);
    }
    if (_opened(DoorId.mainGate, before, now)) say(VoiceLine.beaten);
  }

  void _school(GameView before, GameView now) {
    if (now.phase == GamePhase.escaped && before.phase != GamePhase.escaped) {
      say(VoiceLine.escaped);
    }
    if (!now.isPlaying) return;
    if (before.phase == GamePhase.lobby) {
      say(now.level.hasBlackout ? VoiceLine.blackout : VoiceLine.lockdown);
      return;
    }
    if (before.smokeByRoom.isEmpty && now.smokeByRoom.isNotEmpty) {
      say(VoiceLine.smoke);
    }
    if (_opened(DoorId.front, before, now)) say(VoiceLine.frontDoors);
    if (now.clockRunning && now.secondsLeft <= 60 && before.secondsLeft > 60) {
      say(VoiceLine.lowTime);
    }
    if (now.air < 40 && before.air >= 40) say(VoiceLine.badAir);

    // It keeps trying while they are in there, in case somebody is talking.
    final room = now.evacueeRoom;
    if (_named.contains(room)) return;
    for (final line in VoiceLine.values) {
      if (line.room == room && say(line)) _named.add(room);
    }
  }

  static bool _opened(DoorId door, GameView before, GameView now) =>
      now.isOpen(door) && !before.isOpen(door);
}

extension on GameView {
  bool isOpen(DoorId door) => openDoors.contains(door.name);
}

/// Where a line is in its recording, in seconds.
typedef Cut = ({double start, double length});

/// Reads what the script `e2e/voices.mjs` found in the recordings. A recording
/// that does not have all of its lines is left out.
Map<VoiceLine, Cut> readCuts(String json) {
  final found = jsonDecode(json) as Map<String, dynamic>;
  final cuts = <VoiceLine, Cut>{};
  for (final voice in Voice.values) {
    final lines = VoiceLine.values.where((line) => line.voice == voice);
    final times = found[voice.name] as List<dynamic>? ?? const [];
    if (times.length != lines.length) continue;
    for (final (i, line) in lines.indexed) {
      final [start as num, length as num] = times[i] as List<dynamic>;
      cuts[line] = (start: start.toDouble(), length: length.toDouble());
    }
  }
  return cuts;
}

/// Plays the recordings, one line at a time. Without recordings it stays
/// silent, and nothing else changes.
class VoicePlayer {
  VoicePlayer({
    this._cuts = const {},
    this.start = speaker.speak,
    this.stop = speaker.hush,
  }) {
    soundOn.addListener(_onSound);
  }

  final void Function(Voice voice, double start, double length) start;
  final void Function() stop;
  Map<VoiceLine, Cut> _cuts;

  /// What is being said, to show it on screen as well.
  final ValueNotifier<VoiceLine?> speaking = ValueNotifier(null);
  VoiceLine? _next;
  Timer? _end;

  static const _folder = 'assets/voices';

  Future<void> load() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final files = manifest.listAssets().toSet();
      if (!files.contains('$_folder/cuts.json')) return;
      final cuts = readCuts(await rootBundle.loadString('$_folder/cuts.json'));
      for (final voice in Voice.values) {
        final file = '$_folder/${voice.name}.mp3';
        if (files.contains(file) &&
            cuts.keys.any((line) => line.voice == voice)) {
          await speaker.loadVoice(voice, await rootBundle.load(file));
        } else {
          cuts.removeWhere((line, _) => line.voice == voice);
        }
      }
      _cuts = cuts;
    } catch (error) {
      // The game works without voices.
      debugPrint('No voices: $error');
    }
  }

  /// Returns false when the line has to wait or cannot be said at all.
  bool say(VoiceLine line) {
    if (!_cuts.containsKey(line)) return false;
    final now = speaking.value;
    if (now == null) {
      _play(line);
    } else if (line.room != null) {
      return false;
    } else if (now.room != null) {
      // The name of a room gives way to anything else.
      stop();
      _play(line);
    } else {
      _next = line;
    }
    return true;
  }

  void _play(VoiceLine line) {
    final (start: from, :length) = _cuts[line]!;
    speaking.value = line;
    // With the sound off, the words are still on screen.
    if (soundOn.value) start(line.voice, from, length);
    _end?.cancel();
    _end = Timer(Duration(milliseconds: (length * 1000).round() + 900), () {
      final next = _next;
      _next = null;
      next == null ? speaking.value = null : _play(next);
    });
  }

  void _onSound() {
    if (!soundOn.value) stop();
  }

  void dispose() {
    soundOn.removeListener(_onSound);
    _end?.cancel();
    stop();
    speaking.dispose();
  }
}
