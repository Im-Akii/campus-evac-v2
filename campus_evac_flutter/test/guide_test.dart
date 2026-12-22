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
    at,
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
    expect(wayTo(RoomId.yard, RoomId.yard), 'Gate release');
    expect(
      wayTo(RoomId.yard, RoomId.yard, step: MissionStep.evacuate),
      'Assembly point',
    );
  });

  test('the way never points at a computer in the lab', () {
    for (final step in MissionStep.values) {
      final label = wayTo(RoomId.lab, RoomId.lab, step: step);
      expect(label, anyOf(isNull, isNot(startsWith('PC'))));
    }
  });

  test('there is nothing to walk to while the warden decides', () {
    for (final room in RoomId.values) {
      expect(wayTo(room, room, step: MissionStep.authorize), isNull);
    }
  });

  group('the device in front', () {
    final computer = deviceById('PC-01')!;

    Device? inFront(double yaw, {RoomId mission = RoomId.lab}) => deviceInFront(
      gameView(mission: mission),
      computer.x - 1.2,
      computer.z,
      yaw,
    );

    test('is the one the evacuee looks at', () {
      expect(inFront(math.pi / 2), computer);
      expect(inFront(-math.pi / 2), isNull);
      // After turning round many times it is still the same direction.
      expect(inFront(math.pi / 2 + 6 * math.pi), computer);
      expect(inFront(math.pi / 2 - 6 * math.pi), computer);
    });

    test('has no use in another room\'s incident', () {
      expect(inFront(math.pi / 2, mission: RoomId.cafeteria), isNull);
    });

    test('is nothing once the room is secured', () {
      final view = gameView(mission: RoomId.lab, step: MissionStep.secured);
      expect(
        deviceInFront(view, computer.x - 1.2, computer.z, math.pi / 2),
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
