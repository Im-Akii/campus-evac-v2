import 'package:campus_evac/ui/material.dart';
import 'package:campus_evac/ui/theme.dart';
import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter_test/flutter_test.dart';

/// A game in the middle of a room, as one player's app receives it.
GameView gameView({
  PlayerRole role = PlayerRole.evacuee,
  GamePhase phase = GamePhase.playing,
  RoomId mission = RoomId.library,
  MissionStep step = MissionStep.investigate,
  double x = spawnX,
  double z = spawnZ,
  List<String> marks = const [],
  bool cardTaken = true,
  EvacueePanel? evacuee,
  WardenPanel? warden,
}) => GameView(
  code: 'TEST',
  role: role,
  phase: phase,
  difficulty: 'recruit',
  partnerJoined: true,
  partnerConnected: true,
  lastAction: 0,
  clockRunning: mission != RoomId.foyer,
  secondsLeft: 300,
  air: 90,
  smokeByRoom: {for (final room in RoomId.values) room.name: 0.0},
  openDoors: [for (final door in doors.take(mission.index)) door.id.name],
  evacueeX: x,
  evacueeZ: z,
  evacueeYaw: 0,
  correctionId: 1,
  mission: mission.name,
  step: step,
  objective: 'Do the next thing.',
  roomsSecured: 0,
  wrongChoices: 0,
  marks: marks,
  cardTaken: cardTaken,
  evacuee: evacuee,
  warden: warden,
);

/// Shows [child] the way the app would, on a laptop screen.
Future<void> show(WidgetTester tester, Widget child) {
  tester.view
    ..physicalSize = const Size(1366, 768)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(),
      home: Scaffold(body: child),
    ),
  );
}
