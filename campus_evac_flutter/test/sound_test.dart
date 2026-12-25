import 'package:campus_evac/game/sound.dart';
import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter_test/flutter_test.dart';

import 'views.dart';

void main() {
  List<Cue> heard(List<GameView> views, {PlayerRole role = PlayerRole.warden}) {
    final cues = <Cue>[];
    final effects = SoundEffects(roles: () => {role}, play: cues.add);
    views.forEach(effects.follow);
    return cues;
  }

  final view = gameView(mission: RoomId.lab);

  test('joining a running game is silent', () {
    expect(heard([view]), isEmpty);
    expect(heard([view, view]), isEmpty);
  });

  test('each room has its own sound when it is secured', () {
    Cue opened(RoomId room) => heard([
      gameView(mission: room),
      gameView(mission: room).copyWith(
        notice: Notice(id: 3, good: true, title: 'Secured', text: 'Well done.'),
      ),
    ]).single;
    expect(opened(RoomId.foyer), Cue.secured);
    expect(opened(RoomId.library), Cue.secured);
    expect(opened(RoomId.lab), Cue.isolated);
    expect(opened(RoomId.cafeteria), Cue.revoked);
    expect(opened(RoomId.yard), Cue.gate);
    expect(opened(RoomId.gym), Cue.isolated);
    expect(opened(RoomId.field), Cue.gate);
  });

  test('a message is heard once, and only by the other player', () {
    ChatMessage message(int id, {required bool mine}) =>
        ChatMessage(id: id, mine: mine, text: 'Hi');
    final quiet = view.copyWith(phase: GamePhase.lobby);
    final spoken = quiet.copyWith(messages: [message(1, mine: false)]);
    expect(heard([quiet, spoken, spoken]), [Cue.message]);
    expect(
      heard([
        quiet,
        quiet.copyWith(messages: [message(1, mine: true)]),
      ]),
      isEmpty,
    );
  });

  test('only the warden is told that it is their turn', () {
    final turn = [view, view.copyWith(step: MissionStep.authorize)];
    expect(heard(turn), [Cue.yourTurn]);
    expect(heard(turn, role: PlayerRole.evacuee), isEmpty);
  });

  test('only the evacuee hears a new marker, and not a removed one', () {
    final marked = view.copyWith(marks: ['PC-01']);
    expect(heard([view, marked, view], role: PlayerRole.evacuee), [Cue.mark]);
    expect(heard([view, marked, view]), isEmpty);
  });

  test('a mistake sounds once', () {
    final wrong = view.copyWith(
      notice: Notice(id: 4, good: false, title: 'Wrong', text: 'Try again.'),
    );
    expect(heard([view, wrong, wrong]), [Cue.wrong]);
  });

  test('air and time warn on the way down only', () {
    GameView air(double air) => view.copyWith(air: air);
    expect(heard([air(52), air(49), air(45), air(39)]), [
      Cue.lowAir,
      Cue.lowAir,
    ]);
    expect(heard([air(39), air(45), air(52)]), isEmpty);
    GameView left(double seconds) => view.copyWith(secondsLeft: seconds);
    expect(heard([left(60.1), left(59.9), left(59.7)]), [Cue.alarm]);
    expect(heard([left(10.1), left(9.9), left(9.7)]), [Cue.tick]);
  });
}
