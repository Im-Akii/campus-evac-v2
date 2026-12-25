import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:flutter/foundation.dart';

import 'sound_stub.dart'
    if (dart.library.js_interop) 'sound_web.dart'
    as speaker;

/// Everything the game can sound like. All of it is short and quiet, so the
/// players can keep talking, and all of it can be seen on screen as well.
enum Cue {
  step,

  /// Opening a screen or pressing something.
  press,
  scan,

  /// The warden put a marker up.
  mark,

  /// The partner wrote something.
  message,

  /// The evacuee acted, so the warden is next.
  yourTurn,
  secured,
  wrong,
  isolated,
  revoked,
  gate,
  alarm,
  lowAir,
  tick,
  escaped,
  failed,
}

/// Whether this player wants sound.
final ValueNotifier<bool> soundOn = ValueNotifier(true);

void playCue(Cue cue) {
  if (soundOn.value) speaker.play(cue);
}

/// Turns changes in the game into sounds.
class SoundEffects {
  SoundEffects({required this.roles, this.play = playCue});

  /// The seats at this screen: one, or both when somebody plays alone.
  final Set<PlayerRole> Function() roles;
  final void Function(Cue cue) play;

  GameView? _last;

  void follow(GameView now) {
    final before = _last;
    _last = now;
    if (before == null) return;
    final heard = before.messages.lastOrNull?.id ?? 0;
    if (roles().length == 1 &&
        now.messages.any((message) => !message.mine && message.id > heard)) {
      play(Cue.message);
    }
    if (now.phase != before.phase) {
      if (now.phase == GamePhase.escaped) play(Cue.escaped);
      if (now.phase == GamePhase.failed) play(Cue.failed);
    }
    if (now.phase != GamePhase.playing || before.phase == GamePhase.lobby) {
      return;
    }
    final notice = now.notice;
    final isNews = notice != null && notice.id != before.notice?.id;
    if (isNews && notice.good) {
      play(switch (now.mission) {
        'lab' => Cue.isolated,
        'cafeteria' => Cue.revoked,
        'yard' || 'field' || 'gate' => Cue.gate,
        'gym' => Cue.isolated,
        _ => Cue.secured,
      });
    }
    if (isNews && !notice.good) play(Cue.wrong);
    if (roles().contains(PlayerRole.warden) &&
        now.step == MissionStep.authorize &&
        before.step != MissionStep.authorize) {
      play(Cue.yourTurn);
    }
    if (roles().contains(PlayerRole.evacuee) &&
        now.marks.any((mark) => !before.marks.contains(mark))) {
      play(Cue.mark);
    }

    if (!now.clockRunning) return;
    bool passed(double seconds) =>
        now.secondsLeft <= seconds && before.secondsLeft > seconds;
    // When the lockdown timer starts, and when it is nearly over.
    if (!before.clockRunning || passed(60)) play(Cue.alarm);
    if (now.secondsLeft <= 30 &&
        now.secondsLeft.ceil() < before.secondsLeft.ceil()) {
      play(Cue.tick);
    }
    // At 50%, 40%, 30% and so on, only on the way down.
    if (now.air < 50 && (now.air / 10).ceil() < (before.air / 10).ceil()) {
      play(Cue.lowAir);
    }
  }
}
