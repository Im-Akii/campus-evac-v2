import 'layout.dart';

/// How smoke fills one room.
class SmokeProfile {
  const SmokeProfile({
    required this.startSeconds,
    required this.riseSeconds,
    required this.peak,
  });

  /// Seconds into the game before smoke arrives.
  final double startSeconds;

  /// Seconds from the first smoke to the peak.
  final double riseSeconds;

  /// Thickest smoke in this room, from 0 to 1.
  final double peak;
}

/// Smoke follows the evacuee's route, so waiting is never safe.
/// The yard is outdoors and always clear.
const Map<RoomId, SmokeProfile> smokeProfiles = {
  RoomId.foyer: SmokeProfile(startSeconds: 15, riseSeconds: 70, peak: 0.95),
  RoomId.library: SmokeProfile(startSeconds: 90, riseSeconds: 90, peak: 0.9),
  RoomId.lab: SmokeProfile(startSeconds: 200, riseSeconds: 90, peak: 0.9),
  RoomId.cafeteria: SmokeProfile(startSeconds: 310, riseSeconds: 80, peak: 0.9),
  RoomId.yard: SmokeProfile(
    startSeconds: double.infinity,
    riseSeconds: 1,
    peak: 0,
  ),
};

/// Below this the air is still safe to breathe.
const double breathableSmoke = 0.25;
const double fullAir = 100;
const double _airDrainPerSecond = 3.2;
const double _airRecoveryPerSecond = 1.5;

/// Smoke in a room from 0 to 1. [smokeSeconds] is the time played plus every
/// penalty for a wrong answer.
double smokeIn(RoomId room, double smokeSeconds) {
  final profile = smokeProfiles[room]!;
  if (profile.peak <= 0 || !profile.startSeconds.isFinite) return 0;
  final t = ((smokeSeconds - profile.startSeconds) / profile.riseSeconds).clamp(
    0.0,
    1.0,
  );
  // Ease both ends so the fog never jumps.
  return profile.peak * t * t * (3 - 2 * t);
}

/// The evacuee's air after [seconds] in smoke of the given thickness.
double airAfter(double air, double smoke, double seconds) {
  final change = smoke > breathableSmoke
      ? -_airDrainPerSecond * (smoke - breathableSmoke) / (1 - breathableSmoke)
      : _airRecoveryPerSecond;
  return (air + change * seconds).clamp(0.0, fullAir);
}
