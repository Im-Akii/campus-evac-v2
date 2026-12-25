import 'dart:io';

import 'package:campus_evac/ui/material.dart';
import 'package:campus_evac/ui/phone_size.dart';
import 'package:campus_evac/ui/theme.dart';
import 'package:campus_evac/ui/touch.dart';
import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The incidents of the first level, in order.
const firstLevel = [
  RoomId.foyer,
  RoomId.library,
  RoomId.lab,
  RoomId.cafeteria,
  RoomId.yard,
];

/// Where the evacuee works on an incident.
RoomId placeOf(RoomId incident) => devicesFor(incident).first.room;

/// The doors that are open once the team works on [incident].
Set<DoorId> openOnTheWayTo(RoomId incident) => {
  for (final room in firstLevel.take(firstLevel.indexOf(incident) + 1))
    for (final door in routeBetween(RoomId.foyer, placeOf(room))!) door.id,
};

/// A game in the middle of a room, as one player's app receives it.
GameView gameView({
  PlayerRole role = PlayerRole.evacuee,
  GamePhase phase = GamePhase.playing,
  RoomId mission = RoomId.library,
  MissionStep step = MissionStep.investigate,
  double x = spawnX,
  double z = spawnZ,
  int floor = 0,
  Level level = Level.lockdown,
  PowerZone? zone,
  List<String> marks = const [],
  bool cardTaken = true,
  EvacueePanel? evacuee,
  WardenPanel? warden,
  List<ChatMessage> messages = const [],
}) => GameView(
  code: 'TEST',
  role: role,
  phase: phase,
  levelName: level.name,
  poweredZone: zone?.name,
  partnerJoined: true,
  partnerConnected: true,
  lastAction: 0,
  clockRunning: mission != RoomId.foyer,
  secondsLeft: 300,
  air: 90,
  smokeByRoom: {},
  openDoors: [
    if (firstLevel.contains(mission))
      for (final id in openOnTheWayTo(mission)) id.name,
    if (step == MissionStep.evacuate)
      (level.hasHacker ? DoorId.mainGate : DoorId.front).name,
  ],
  evacueeX: x,
  evacueeZ: z,
  evacueeFloor: floor,
  evacueeYaw: 0,
  correctionId: 1,
  mission: mission.name,
  step: step,
  heading: switch (step) {
    MissionStep.secured when firstLevel.contains(mission) => placeOf(
      firstLevel[firstLevel.indexOf(mission) + 1],
    ),
    MissionStep.evacuate => level.exitRoom,
    _ => placeOf(mission),
  }.name,
  objective: 'Do the next thing.',
  roomsSecured: 0,
  wrongChoices: 0,
  marks: marks,
  cardTaken: cardTaken,
  messages: messages,
  evacuee: evacuee,
  warden: warden,
);

/// Loads real letters, from a font that comes with Flutter. Without them every
/// letter is as wide as it is high, and nothing fits on a phone.
Future<void> loadLetters() async {
  final fonts =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/'
      'material_fonts';
  for (final (family, name) in const [
    ('Overpass_regular', 'Roboto-Regular.ttf'),
    ('Overpass_700', 'Roboto-Bold.ttf'),
  ]) {
    final bytes = File('$fonts/$name').readAsBytesSync();
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  }
}

/// Shows [child] the way the app would, on a laptop with a mouse unless told
/// otherwise.
Future<void> show(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(1366, 768),
  bool touch = false,
  double keyboard = 0,
}) {
  usesTouch.value = touch;
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1
    ..viewInsets = FakeViewPadding(bottom: keyboard);
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(),
      builder: (context, screen) => PhoneSize(child: screen!),
      home: Scaffold(body: child),
    ),
  );
}
