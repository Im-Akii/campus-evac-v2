import 'dart:math';

import 'package:campus_evac_server/src/game/game_room.dart';
import 'package:campus_evac_server/src/generated/protocol.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:test/test.dart';

/// Two players in one room, for tests. They only do what the app could do.
class Team {
  Team({int seed = 1, Level level = Level.lockdown})
    : room = GameRoom('TEST', Random(seed)) {
    room
      ..addSeat(evacuee)
      ..addSeat(warden)
      ..connect(evacuee)
      ..connect(warden);
    // Straight in, so that levels nobody can pick yet are tested too.
    room.level = level;
  }

  /// A team that has just pressed start.
  factory Team.started({
    int seed = 1,
    Level level = Level.lockdown,
  }) {
    final team = Team(seed: seed, level: level);
    expect(team.act(evacuee, InputType.start), isTrue);
    return team;
  }

  /// A team with the incident in [mission] in front of them.
  factory Team.at(
    RoomId mission, {
    int seed = 1,
    Level level = Level.lockdown,
  }) {
    final team = Team.started(seed: seed, level: level);
    while (team.mission != mission) {
      team.solve();
    }
    return team;
  }

  /// A team that has just finished the tutorial.
  factory Team.second({int seed = 1, Level level = Level.lockdown}) =>
      Team.started(seed: seed, level: level)..solve();

  static const evacuee = 'evacuee-token';
  static const warden = 'warden-token';

  final GameRoom room;
  final Map<String, int> _actions = {evacuee: 0, warden: 0};

  GameView get inside => room.viewFor(evacuee);
  GameView get desk => room.viewFor(warden);
  RoomId get mission => RoomId.values.byName(inside.mission);
  List<RoomId> get plan => room.planForTesting;
  String get answer => room.answerForTesting;
  List<String> get targets => desk.warden!.targets;
  String get wrongTarget => targets.firstWhere((target) => target != answer);

  /// Sends one action, numbered the way the app does it.
  bool act(String token, InputType type, [String? target]) => room.handle(
    token,
    PlayerInput(
      type: type,
      target: target,
      action: _actions[token] = _actions[token]! + 1,
    ),
  );

  void wait(double seconds) {
    for (var left = seconds; left > 1e-9; left -= 0.1) {
      room.tick(min(left, 0.1));
    }
  }

  /// Walks to within reach of a device at a legal speed.
  void goTo(Device device) => _walk(
    (spot) => canUse(
      device,
      spot.x,
      spot.z,
      floor: spot.floor,
      reach: deviceReach - 0.3,
    ),
    device.id,
  );

  void goToRoom(RoomId id) =>
      _walk((spot) => roomAt(spot.x, spot.z, spot.floor) == id, id.name);

  void goToAssemblyPoint() =>
      _walk((spot) => isAtAssemblyPoint(spot.x, spot.z), 'assembly');

  /// Does everything needed to secure the current room.
  void solve() {
    final before = mission;
    if (inside.step == MissionStep.takeCard) {
      goTo(deviceOf(DeviceKind.accessCard));
      expect(act(evacuee, InputType.takeCard), isTrue);
    }
    choose(answer);
    expect(act(warden, InputType.authorize, answer), isTrue);
    if (before == plan.last) return;
    expect(inside.step, MissionStep.secured);
    wait(securedSeconds + 0.1);
    expect(mission, plan[plan.indexOf(before) + 1]);
  }

  /// The warden gives [place] power, if it needs any.
  void light(RoomId place) {
    final zone = zoneOf(place);
    if (!room.level.hasBlackout || zone == null) return;
    if (desk.poweredZone == zone.name) return;
    expect(act(warden, InputType.power, zone.name), isTrue);
    wait(powerDelay + 0.1);
  }

  /// The evacuee walks to the right device and acts on [target].
  void choose(String target) {
    final device = room.missionForTesting.deviceFor(target);
    goTo(device);
    light(device.room);
    expect(act(evacuee, InputType.choose, target), isTrue);
  }

  void _walk(bool Function(Spot spot) arrived, String goal) {
    final open = {
      for (final name in inside.openDoors) DoorId.values.byName(name),
    };
    for (final (:x, :z, :floor) in _findPath(
      (x: inside.evacueeX!, z: inside.evacueeZ!, floor: inside.evacueeFloor!),
      arrived,
      open,
      goal,
    )) {
      if (room.phase != GamePhase.playing) return;
      room.tick(_step / walkSpeed);
      final moved = room.handle(
        evacuee,
        PlayerInput(type: InputType.move, x: x, z: z, floor: floor, yaw: 0),
      );
      if (room.phase != GamePhase.playing) return;
      expect(moved, isTrue, reason: 'stuck on the way to $goal at $x, $z');
    }
  }
}

const _step = 0.25;

final Map<String, List<Spot>> _paths = {};

/// The shortest walk over the campus. Remembered, as every game has the same
/// map.
List<Spot> _findPath(
  Spot from,
  bool Function(Spot spot) arrived,
  Set<DoorId> open,
  String goal,
) => _paths.putIfAbsent('$from $goal $open', () {
  final cameFrom = <(int, int, int), (int, int, int)?>{
    (0, 0, from.floor): null,
  };
  final queue = [(0, 0, from.floor)];
  Spot at((int, int, int) cell) => (
    x: from.x + cell.$1 * _step,
    z: from.z + cell.$2 * _step,
    floor: cell.$3,
  );
  for (var i = 0; i < queue.length; i++) {
    final cell = queue[i];
    final here = at(cell);
    if (arrived(here)) {
      final path = <Spot>[];
      for ((int, int, int)? c = cell; c != null; c = cameFrom[c]) {
        path.add(at(c));
      }
      return path.reversed.skip(1).toList();
    }
    for (final (dx, dz) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
      final x = here.x + dx * _step;
      final z = here.z + dz * _step;
      final next = (
        cell.$1 + dx,
        cell.$2 + dz,
        floorAfter(x, z, here.floor),
      );
      if (cameFrom.containsKey(next)) continue;
      final clear = isPathClear(
        here.x,
        here.z,
        x,
        z,
        open,
        floor: here.floor,
      );
      if (!clear) continue;
      cameFrom[next] = cell;
      queue.add(next);
    }
  }
  fail('No way to $goal from $from with $open open');
});
