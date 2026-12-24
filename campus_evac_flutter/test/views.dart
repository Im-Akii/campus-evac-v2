import 'dart:io';

import 'package:campus_evac/ui/material.dart';
import 'package:campus_evac/ui/phone_size.dart';
import 'package:campus_evac/ui/theme.dart';
import 'package:campus_evac/ui/touch.dart';
import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter/services.dart';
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
  List<ChatMessage> messages = const [],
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
