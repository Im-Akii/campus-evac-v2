import 'dart:math' as math;

import 'package:campus_evac/game/guide.dart';
import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter_test/flutter_test.dart';

import 'views.dart';

void main() {
  String? wayTo(
    RoomId mission,
    RoomId at, {
    MissionStep step = MissionStep.investigate,
    bool knowsRoutes = false,
  }) => waypointFor(
    gameView(mission: mission, step: step),
    (
      x: roomById(at).bounds.centerX,
      z: roomById(at).bounds.centerZ,
      floor: roomById(at).floor,
    ),
    knowsRoutes: knowsRoutes,
  )?.label;

  test('every step of the way has something to walk to', () {
    expect(
      wayTo(RoomId.foyer, RoomId.foyer, step: MissionStep.takeCard),
      'Access card',
    );
    expect(wayTo(RoomId.foyer, RoomId.foyer), 'Door reader');
    expect(
      wayTo(RoomId.foyer, RoomId.foyer, step: MissionStep.secured),
      'Library',
    );
    expect(wayTo(RoomId.library, RoomId.foyer), 'Library');
    expect(wayTo(RoomId.library, RoomId.library), 'Mail terminal');
    expect(wayTo(RoomId.lab, RoomId.library), 'Computer Lab');
    expect(wayTo(RoomId.cafeteria, RoomId.cafeteria), 'Campus directory');
    expect(
      wayTo(RoomId.cafeteria, RoomId.cafeteria, knowsRoutes: true),
      'Badge terminal',
    );
    expect(wayTo(RoomId.yard, RoomId.cafeteria), 'Main Hall');
    expect(wayTo(RoomId.yard, RoomId.foyer), 'Front door release');
    expect(
      wayTo(RoomId.yard, RoomId.foyer, step: MissionStep.evacuate),
      'Courtyard',
    );
    expect(
      wayTo(RoomId.yard, RoomId.yard, step: MissionStep.evacuate),
      'Assembly point',
    );
  });

  test('in the blackout the way upstairs waits for the warden', () {
    String? way(RoomId at, {RoomId? stairs}) => waypointFor(
      gameView(
        level: Level.blackout,
        mission: RoomId.serverRoom,
      ).copyWith(stairs: stairs?.name),
      (
        x: roomById(at).bounds.centerX,
        z: roomById(at).bounds.centerZ,
        floor: roomById(at).floor,
      ),
      knowsRoutes: false,
    )?.label;
    expect(way(RoomId.foyer), isNull);
    expect(way(RoomId.foyer, stairs: RoomId.westStairs), 'West Stairs');
    expect(way(RoomId.library, stairs: RoomId.eastStairs), 'East Stairs');
    // On the same floor the arrow is always there.
    expect(way(RoomId.upperWest), 'Server Room');
    expect(way(RoomId.upperEast), 'Server Room');
    expect(way(RoomId.serverRoom), 'Backup drives');
  });

  test('on the last level the way leads across the grounds', () {
    String? way(
      RoomId mission,
      double x,
      double z, {
      MissionStep step = MissionStep.investigate,
      Set<DoorId> open = const {DoorId.front, DoorId.fieldGate},
    }) => waypointFor(
      gameView(
        level: Level.fightBack,
        mission: mission,
        step: step,
      ).copyWith(openDoors: [for (final door in open) door.name]),
      (x: x, z: z, floor: 0),
      knowsRoutes: false,
    )?.label;
    expect(way(RoomId.gym, 0, 3), RoomId.gym.label);
    expect(way(RoomId.gym, 0, 20), RoomId.gym.label);
    expect(way(RoomId.gym, -20, 20), 'Wi-Fi scanner');
    expect(way(RoomId.field, -20, 20), 'Courtyard');
    // Through the open gate, and to its panel once it has locked again.
    expect(way(RoomId.field, 0, 22), RoomId.field.label);
    expect(way(RoomId.field, 0, 26, open: {DoorId.front}), 'Gate lock');
    expect(way(RoomId.gate, 0, 50), 'Gate terminal');
    expect(way(RoomId.gate, 0, 50, step: MissionStep.evacuate), 'Main Gate');
    expect(
      way(RoomId.gate, 0, 76, step: MissionStep.evacuate),
      'Assembly point',
    );
  });

  test('the gate has nothing to read until it locks again', () {
    final panel = deviceOf(DeviceKind.gatePanel);
    Device? near(Set<DoorId> open) => deviceInFront(
      gameView(level: Level.fightBack, mission: RoomId.field).copyWith(
        openDoors: [for (final door in open) door.name],
      ),
      panel.x,
      panel.z - 1.2,
      math.pi,
    );
    expect(near({DoorId.fieldGate}), isNull);
    expect(near({})?.id, panel.id);
    final view = gameView(level: Level.fightBack, mission: RoomId.field);
    expect(promptFor(view, panel).ready, isFalse);
    expect(
      promptFor(
        view.copyWith(evacuee: EvacueePanel(gateCode: '4711')),
        panel,
      ),
      (label: 'Read the code', ready: true),
    );
  });

  test('nothing works without power', () {
    final drives = deviceOf(DeviceKind.backupRack);
    GameView view(PowerZone? zone) => gameView(
      level: Level.blackout,
      mission: RoomId.serverRoom,
      zone: zone,
    );
    expect(promptFor(view(null), drives).ready, isFalse);
    expect(promptFor(view(PowerZone.groundEast), drives).ready, isFalse);
    expect(promptFor(view(PowerZone.firstEast), drives).ready, isTrue);
    expect(
      promptFor(
        view(PowerZone.firstEast).copyWith(powerIn: 1.5),
        drives,
      ).ready,
      isFalse,
    );
  });

  test('the way never points at a computer in the lab', () {
    for (final step in MissionStep.values) {
      if (step == MissionStep.evacuate) continue;
      final label = wayTo(RoomId.lab, RoomId.lab, step: step);
      expect(label, anyOf(isNull, isNot(startsWith('PC'))));
    }
  });

  test('there is nothing to walk to while the warden decides', () {
    for (final room in firstLevel) {
      expect(wayTo(room, placeOf(room), step: MissionStep.authorize), isNull);
    }
  });

  group('the device in front', () {
    final computer = deviceById('PC-01')!;

    Device? inFront(double yaw, {RoomId mission = RoomId.lab}) => deviceInFront(
      gameView(mission: mission),
      computer.x,
      computer.z + 1.2,
      yaw,
    );

    test('is the one the evacuee looks at', () {
      expect(inFront(0), computer);
      expect(inFront(math.pi), isNull);
      // After turning round many times it is still the same direction.
      expect(inFront(6 * math.pi), computer);
      expect(inFront(-6 * math.pi), computer);
    });

    test('has no use in another room\'s incident', () {
      expect(inFront(0, mission: RoomId.cafeteria), isNull);
    });

    test('is nothing once the room is secured', () {
      final view = gameView(mission: RoomId.lab, step: MissionStep.secured);
      expect(
        deviceInFront(view, computer.x, computer.z + 1.2, 0),
        isNull,
      );
    });
  });

  test('the reader needs the card first, and only once', () {
    final reader = deviceOf(DeviceKind.cardReader);
    bool ready(MissionStep step) =>
        promptFor(gameView(mission: RoomId.foyer, step: step), reader).ready;
    expect(ready(MissionStep.takeCard), isFalse);
    expect(ready(MissionStep.investigate), isTrue);
    expect(ready(MissionStep.authorize), isFalse);
  });
}
