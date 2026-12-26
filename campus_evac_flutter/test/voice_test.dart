import 'dart:io';

import 'package:campus_evac/game/sound.dart';
import 'package:campus_evac/game/voice.dart';
import 'package:campus_evac/ui/panels.dart';
import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter_test/flutter_test.dart';

import 'views.dart';

void main() {
  List<VoiceLine> said(
    List<GameView> views, {
    Set<PlayerRole> roles = const {PlayerRole.evacuee},
    bool Function(VoiceLine line)? room,
  }) {
    final lines = <VoiceLine>[];
    final guide = VoiceGuide(
      roles: () => roles,
      say: (line) {
        if (room != null && !room(line)) return false;
        lines.add(line);
        return true;
      },
    );
    views.forEach(guide.follow);
    return lines;
  }

  GameView inRoom(RoomId room, {Level level = Level.lockdown}) {
    final Room(:bounds, :floor) = roomById(room);
    return gameView(
      level: level,
      x: bounds.centerX,
      z: bounds.centerZ,
      floor: floor,
    );
  }

  final hall = inRoom(RoomId.foyer);
  final lobby = hall.copyWith(phase: GamePhase.lobby);

  test('every line is in the guide for the recordings, in the same order', () {
    final guide = File('assets/voices/README.md').readAsStringSync();
    for (final voice in Voice.values) {
      final text = guide.split('## ${voice.name}.mp3')[1].split('```')[1];
      expect(
        [
          for (final line in text.trim().split('\n'))
            line.replaceAll(RegExp('<break.*>'), '').trim(),
        ],
        [
          for (final line in VoiceLine.values)
            if (line.voice == voice) line.words,
        ],
      );
    }
  });

  test('the school says what is going on when the game starts', () {
    expect(said([lobby, hall]), [VoiceLine.lockdown]);
    expect(
      said([
        lobby.copyWith(levelName: 'blackout'),
        hall.copyWith(levelName: 'blackout'),
      ]),
      [VoiceLine.blackout],
    );
    expect(said([hall, hall]), isEmpty);
  });

  test('a room is named once, when the evacuee first walks in', () {
    final library = inRoom(RoomId.library);
    expect(said([hall, library, library, hall, library]), [VoiceLine.library]);
    // Back in a running game after reloading the page.
    expect(said([library, library]), isEmpty);
    // The next game starts from the beginning.
    expect(said([hall, library, lobby, hall, library]), [
      VoiceLine.library,
      VoiceLine.lockdown,
      VoiceLine.library,
    ]);
    expect(said([hall, inRoom(RoomId.westCorridor)]), isEmpty);
    expect(said([hall, library], roles: {PlayerRole.warden}), isEmpty);
  });

  test('the name of a room waits until nobody else is talking', () {
    final library = inRoom(RoomId.library);
    var tries = 0;
    expect(
      said([
        hall,
        library,
        library,
        library,
        library,
      ], room: (_) => ++tries > 2),
      [VoiceLine.library],
    );
  });

  test('smoke, bad air, the last minute and the way out are announced', () {
    expect(
      said([
        hall,
        hall.copyWith(smokeByRoom: {'library': 0.1}),
      ]),
      [
        VoiceLine.smoke,
      ],
    );
    expect(said([hall.copyWith(air: 41), hall.copyWith(air: 39.5)]), [
      VoiceLine.badAir,
    ]);
    expect(
      said([
        hall.copyWith(secondsLeft: 60.1),
        hall.copyWith(secondsLeft: 59.9),
        hall.copyWith(secondsLeft: 59.7),
      ]),
      [VoiceLine.lowTime],
    );
    expect(
      said([
        hall,
        hall.copyWith(openDoors: [DoorId.front.name]),
      ]),
      [
        VoiceLine.frontDoors,
      ],
    );
    expect(said([hall, hall.copyWith(phase: GamePhase.escaped)]), [
      VoiceLine.escaped,
    ]);
  });

  test('the hacker talks to both players, and only on the last level', () {
    final gate = [DoorId.fieldGate.name];
    List<GameView> game(Level level) => [
      for (final view in [
        hall.copyWith(clockRunning: false),
        hall.copyWith(openDoors: gate),
        hall.copyWith(openDoors: []),
        hall.copyWith(
          notice: Notice(id: 7, good: false, title: fakeMessageTitle, text: ''),
        ),
        hall.copyWith(openDoors: [DoorId.mainGate.name]),
      ])
        view.copyWith(levelName: level.name),
    ];
    for (final role in PlayerRole.values) {
      expect(said(game(Level.fightBack), roles: {role}), [
        VoiceLine.hello,
        VoiceLine.gate,
        VoiceLine.fooled,
        VoiceLine.beaten,
      ]);
      expect(said(game(Level.blackout), roles: {role}), isEmpty);
    }
  });

  test('the hacker keeps quiet about the fake message while it is there', () {
    final view = hall.copyWith(levelName: Level.fightBack.name);
    expect(
      said(
        [
          view,
          view.copyWith(
            warden: WardenPanel(targets: [], fakeMessage: 'Message 2'),
          ),
        ],
        roles: {PlayerRole.warden},
      ),
      isEmpty,
    );
  });

  test('a recording counts only with all of its lines', () {
    String cuts(int hacker) =>
        '{"hacker":[${List.filled(hacker, '[1.5,2]').join(',')}]}';
    expect(readCuts(cuts(3)), isEmpty);
    expect(readCuts(cuts(4)).keys, [
      VoiceLine.hello,
      VoiceLine.gate,
      VoiceLine.fooled,
      VoiceLine.beaten,
    ]);
    expect(readCuts(cuts(4))[VoiceLine.gate], (start: 1.5, length: 2.0));
  });

  group('the player', () {
    late List<double> played;
    late int stopped;
    late VoicePlayer player;

    setUp(() {
      played = [];
      stopped = 0;
      player = VoicePlayer(
        cuts: {
          for (final line in VoiceLine.values)
            if (line != VoiceLine.gym)
              line: (start: line.index.toDouble(), length: 2),
        },
        start: (_, start, _) => played.add(start),
        stop: () => stopped++,
      );
    });

    testWidgets('says one line after the other', (tester) async {
      expect(player.say(VoiceLine.lockdown), isTrue);
      expect(player.say(VoiceLine.library), isFalse);
      expect(player.say(VoiceLine.smoke), isTrue);
      expect(played, [VoiceLine.lockdown.index]);
      await tester.pump(const Duration(seconds: 3));
      expect(player.speaking.value, VoiceLine.smoke);
      await tester.pump(const Duration(seconds: 3));
      expect(player.speaking.value, isNull);
      expect(played, [VoiceLine.lockdown.index, VoiceLine.smoke.index]);
      player.dispose();
    });

    testWidgets('lets anything else interrupt the name of a room', (
      tester,
    ) async {
      player
        ..say(VoiceLine.library)
        ..say(VoiceLine.gate);
      expect(stopped, 1);
      expect(player.speaking.value, VoiceLine.gate);
      player.dispose();
    });

    testWidgets('has nothing to say without a recording', (tester) async {
      expect(player.say(VoiceLine.gym), isFalse);
      expect(player.speaking.value, isNull);
      player.dispose();
    });

    testWidgets('shows the words with the sound off', (tester) async {
      soundOn.value = false;
      addTearDown(() => soundOn.value = true);
      await show(tester, VoiceCaption(player.speaking));
      player.say(VoiceLine.gate);
      await tester.pump();
      expect(find.text('Going somewhere?'), findsOneWidget);
      expect(played, isEmpty);
      await tester.pump(const Duration(seconds: 3));
      player.say(VoiceLine.lab);
      await tester.pump();
      expect(find.text('Computer Lab'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Computer Lab'), findsNothing);
      player.dispose();
    });
  });
}
