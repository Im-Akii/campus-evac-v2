import 'dart:math' as math;

import 'package:campus_evac/game/game_connection.dart';
import 'package:campus_evac/game/walker.dart';
import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter_test/flutter_test.dart';

import 'views.dart';

class FakeConnection extends Fake implements GameConnection {
  @override
  GameView? view = gameView(mission: RoomId.foyer);

  @override
  bool online = true;

  final sent = <PlayerInput>[];

  @override
  void send(PlayerInput input) => sent.add(input);
}

void main() {
  late FakeConnection connection;
  late Walker walker;

  setUp(() {
    connection = FakeConnection();
    walker = Walker(connection);
  });

  void walkFor(double seconds) {
    for (var t = 0.0; t < seconds; t += 1 / 60) {
      walker.step(1 / 60);
    }
  }

  test('forward goes the way the camera faces', () {
    walker.forward = 1;
    walkFor(1);
    expect(walker.x, closeTo(spawnX, 0.01));
    expect(walker.z, closeTo(spawnZ - walkSpeed, 0.1));

    walker.yaw = math.pi / 2;
    final before = walker.x;
    walkFor(0.5);
    expect(walker.x, greaterThan(before + 1));
  });

  test('right is to the right', () {
    walker.strafe = 1;
    walkFor(0.5);
    expect(walker.x, greaterThan(spawnX + 1));
  });

  test('walking diagonally is not faster', () {
    walker
      ..forward = 1
      ..strafe = 1;
    walkFor(0.5);
    expect(walker.walked, lessThan(walkSpeed * 0.5 + 0.1));
  });

  test('running is faster, and only while walking', () {
    walker.running = true;
    walkFor(0.5);
    expect(walker.z, spawnZ);
    walker.forward = 1;
    walkFor(1);
    expect(walker.z, closeTo(spawnZ - runSpeed, 0.15));
  });

  test('a locked door stops the walk', () {
    walker
      ..x = 4
      ..z = 2
      ..yaw = math.pi / 2
      ..forward = 1;
    walkFor(3);
    expect(roomAt(walker.x, walker.z), RoomId.foyer);
  });

  test('climbs the stairs and says which floor it is on', () {
    connection.view = gameView(mission: RoomId.foyer).copyWith(
      openDoors: [for (final id in DoorId.values) id.name],
    );
    walker
      ..x = 28.5
      ..z = 1
      ..forward = 1;
    walkFor(2.9);
    expect(walker.floor, 0);
    walker.yaw = -math.pi / 2;
    walkFor(0.9);
    expect(walker.floor, 1);
    walker.report();
    expect(connection.sent.last.floor, 1);
  });

  test('jumps back when the server corrects it', () {
    walker.forward = 1;
    walkFor(1);
    walker.forward = 0;
    connection.view = connection.view!.copyWith(correctionId: 2);
    walker.step(1 / 60);
    expect(walker.z, spawnZ);
  });

  test('stands still while the game is paused or offline', () {
    walker.forward = 1;
    connection.online = false;
    walkFor(1);
    connection
      ..online = true
      ..view = connection.view!.copyWith(phase: GamePhase.paused);
    walkFor(1);
    expect(walker.z, spawnZ);
    expect(connection.sent, isEmpty);
  });

  test('reports where it is right away before an action', () {
    walker.x = 1;
    walker.report();
    walker.report();
    expect(connection.sent.single.x, 1);
  });

  test('reports about ten positions a second, and none when idle', () {
    walker.forward = 1;
    walkFor(1);
    expect(connection.sent.length, inInclusiveRange(8, 11));
    walker.forward = 0;
    walkFor(0.2);
    connection.sent.clear();
    walkFor(1);
    expect(connection.sent, isEmpty);
  });
}
