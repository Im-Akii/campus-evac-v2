import 'dart:math' as math;

import 'layout.dart';

/// How long smoke takes from one room to the next.
const double _throughOpenDoor = 55;
const double _throughClosedDoor = 100;

/// Smoke follows the team into a room this long after they secure it.
const double _followSeconds = 12;

/// Seconds from the first smoke in a room to the thickest.
const double _riseSeconds = 80;
const double _peak = 0.92;

/// Below this the air is still safe to breathe.
const double breathableSmoke = 0.25;
const double fullAir = 100;
const double _airDrainPerSecond = 3.2;
const double _airRecoveryPerSecond = 2;

/// Rooms with windows that open. The smoke never fills them.
const cleanRooms = {RoomId.classroomA, RoomId.classroomB, RoomId.gym};

/// Whether smoke ever gets into [room].
bool canFill(RoomId room) => !room.isOutdoors && !cleanRooms.contains(room);

/// How thick smoke is, from 0 to 1, a while after it reached a room.
double smokeAfter(double seconds) {
  final t = (seconds / _riseSeconds).clamp(0.0, 1.0);
  // Ease both ends so the fog never jumps.
  return _peak * t * t * (3 - 2 * t);
}

/// Smoke that starts in one room and spreads through the doors: quickly
/// through open ones, slowly through closed ones.
class SmokeSpread {
  SmokeSpread(
    this.source, {
    required this.open,
    this.startsAfter = 6,
    this.slowness = 1,
  });

  final RoomId source;

  /// The rooms it can get to.
  final Set<RoomId> open;

  /// Seconds, on the smoke's own clock, until it breaks out.
  final double startsAfter;

  /// How much longer than usual it takes through every door.
  final double slowness;

  double _clock = 0;

  /// When it reached each room, or will.
  final Map<RoomId, double> _reached = {};

  /// How far it has come through each door, from 0 to 1.
  final Map<DoorId, double> _through = {};

  /// Moves the smoke forward by [seconds] on its own clock.
  void tick(double seconds, Set<DoorId> openDoors) {
    if (_reached.isEmpty) _reached[source] = startsAfter;
    // In small steps, so that one long tick is the same as many short ones.
    for (var left = seconds; left > 1e-9; left -= 0.5) {
      final step = math.min(left, 0.5);
      _clock += step;
      for (final door in doors) {
        final from = _isIn(door.from);
        if (from == _isIn(door.to)) continue;
        final next = from ? door.to : door.from;
        if (!_spreadsTo(next)) continue;
        final time = openDoors.contains(door.id)
            ? _throughOpenDoor
            : _throughClosedDoor;
        final through = (_through[door.id] ?? 0) + step / (time * slowness);
        _through[door.id] = through;
        if (through >= 1) _reach(next, _clock);
      }
    }
  }

  /// Smoke comes after the team into a room they have finished with.
  void follow(RoomId room) {
    if (_spreadsTo(room)) _reach(room, _clock + _followSeconds);
  }

  double thicknessIn(RoomId room) {
    final reached = _reached[room];
    return reached == null ? 0 : smokeAfter(_clock - reached);
  }

  bool _isIn(RoomId room) => (_reached[room] ?? double.infinity) <= _clock;
  bool _spreadsTo(RoomId room) => open.contains(room) && canFill(room);
  void _reach(RoomId room, double at) =>
      _reached[room] = math.min(_reached[room] ?? double.infinity, at);
}

/// The evacuee's air after [seconds] in smoke of the given thickness.
double airAfter(double air, double smoke, double seconds) {
  final change = smoke > breathableSmoke
      ? -_airDrainPerSecond * (smoke - breathableSmoke) / (1 - breathableSmoke)
      : _airRecoveryPerSecond;
  return (air + change * seconds).clamp(0.0, fullAir);
}
