import 'dart:math';

import 'package:campus_evac_server/src/game/game_room.dart';
import 'package:campus_evac_server/src/generated/protocol.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:test/test.dart';

/// Two players in one room, for tests. They only do what the app could do.
class Team {
  Team({int seed = 1, Difficulty difficulty = Difficulty.recruit})
    : room = GameRoom('TEST', Random(seed)) {
    room
      ..addSeat(evacuee)
      ..addSeat(warden)
      ..connect(evacuee)
      ..connect(warden);
    act(warden, InputType.setDifficulty, difficulty.name);
  }

  /// A team that has just pressed start.
  factory Team.started({
    int seed = 1,
    Difficulty difficulty = Difficulty.recruit,
  }) {
    final team = Team(seed: seed, difficulty: difficulty);
    expect(team.act(evacuee, InputType.start), isTrue);
    return team;
  }

  /// A team with the incident in [mission] in front of them.
  factory Team.at(
    RoomId mission, {
    int seed = 1,
    Difficulty difficulty = Difficulty.recruit,
  }) {
    final team = Team.started(seed: seed, difficulty: difficulty);
    while (team.mission != mission) {
      team.solve();
    }
    return team;
  }

  static const evacuee = 'evacuee-token';
  static const warden = 'warden-token';

  final GameRoom room;
  final Map<String, int> _actions = {evacuee: 0, warden: 0};

  GameView get inside => room.viewFor(evacuee);
  GameView get desk => room.viewFor(warden);
  RoomId get mission => RoomId.values.byName(inside.mission);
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
    (x, z) => canUse(device, x, z, reach: deviceReach - 0.3),
    device.id,
  );

  void goToRoom(RoomId id) => _walk(
    (x, z) => rooms[id.index].bounds.contains(x, z) && roomAt(x, z) == id,
    id.name,
  );

  void goToAssemblyPoint() => _walk(isAtAssemblyPoint, 'assembly');

  /// Does everything needed to secure the current room.
  void solve() {
    final before = mission;
    if (inside.step == MissionStep.takeCard) {
      goTo(deviceOf(DeviceKind.accessCard));
      expect(act(evacuee, InputType.takeCard), isTrue);
    }
    choose(answer);
    expect(act(warden, InputType.authorize, answer), isTrue);
    if (before == RoomId.yard) return;
    expect(inside.step, MissionStep.secured);
    wait(securedSeconds + 0.1);
    expect(mission, RoomId.values[before.index + 1]);
  }

  /// The evacuee walks to the right device and acts on [target].
  void choose(String target) {
    goTo(room.missionForTesting.deviceFor(target));
    expect(act(evacuee, InputType.choose, target), isTrue);
  }

  void _walk(bool Function(double x, double z) arrived, String goal) {
    final open = {
      for (final name in inside.openDoors) DoorId.values.byName(name),
    };
    for (final (x, z) in _findPath(
      (inside.evacueeX, inside.evacueeZ),
      arrived,
      open,
      goal,
    )) {
      if (room.phase != GamePhase.playing) return;
      room.tick(_step / walkSpeed);
      final moved = room.handle(
        evacuee,
        PlayerInput(type: InputType.move, x: x, z: z, yaw: 0),
      );
      if (room.phase != GamePhase.playing) return;
      expect(moved, isTrue, reason: 'stuck on the way to $goal at $x, $z');
    }
  }
}

const _step = 0.25;

final Map<String, List<(double, double)>> _paths = {};

/// The shortest walk over the floor. Remembered, as every game has the same
/// map.
List<(double, double)> _findPath(
  (double, double) from,
  bool Function(double x, double z) arrived,
  Set<DoorId> open,
  String goal,
) => _paths.putIfAbsent('$from $goal ${open.length}', () {
  final cameFrom = <(int, int), (int, int)?>{(0, 0): null};
  final queue = <(int, int)>[(0, 0)];
  (double, double) at((int, int) cell) =>
      (from.$1 + cell.$1 * _step, from.$2 + cell.$2 * _step);
  for (var i = 0; i < queue.length; i++) {
    final cell = queue[i];
    final (x, z) = at(cell);
    if (arrived(x, z)) {
      final path = <(double, double)>[];
      for ((int, int)? c = cell; c != null; c = cameFrom[c]) {
        path.add(at(c));
      }
      return path.reversed.skip(1).toList();
    }
    for (final (dx, dz) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
      final next = (cell.$1 + dx, cell.$2 + dz);
      if (cameFrom.containsKey(next)) continue;
      final (nx, nz) = at(next);
      if (!isPathClear(x, z, nx, nz, open)) continue;
      cameFrom[next] = cell;
      queue.add(next);
    }
  }
  fail('No way to $goal from $from with $open open');
});
