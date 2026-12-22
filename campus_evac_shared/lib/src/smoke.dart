import 'dart:math' as math;

import 'layout.dart';

/// When smoke reaches each room by itself, on the smoke's own clock. It starts
/// when the tutorial door opens, runs at the speed the difficulty sets, and
/// jumps ahead after a wrong choice. The yard is outdoors and always clear.
const Map<RoomId, double> smokeArrival = {
  RoomId.foyer: 6,
  RoomId.library: 110,
  RoomId.lab: 210,
  RoomId.cafeteria: 300,
};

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

/// Smoke in a room from 0 to 1, at [clock] on the smoke's clock. [securedAt]
/// is when the team secured that room, on the same clock, or null.
double smokeIn(RoomId room, double clock, {double? securedAt}) {
  final arrival = smokeArrival[room];
  if (arrival == null) return 0;
  final start = securedAt == null
      ? arrival
      : math.min(arrival, securedAt + _followSeconds);
  final t = ((clock - start) / _riseSeconds).clamp(0.0, 1.0);
  // Ease both ends so the fog never jumps.
  return _peak * t * t * (3 - 2 * t);
}

/// The evacuee's air after [seconds] in smoke of the given thickness.
double airAfter(double air, double smoke, double seconds) {
  final change = smoke > breathableSmoke
      ? -_airDrainPerSecond * (smoke - breathableSmoke) / (1 - breathableSmoke)
      : _airRecoveryPerSecond;
  return (air + change * seconds).clamp(0.0, fullAir);
}
