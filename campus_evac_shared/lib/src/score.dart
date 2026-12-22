import 'dart:math' as math;

import 'smoke.dart';

/// The team score out of 1000. The same game always gives the same score:
///
/// * Escape, 200: for getting out.
/// * Rooms, 300: 100 for each of the three incident rooms secured.
/// * Accuracy, 300: 100 for each of those rooms, less 40 for every wrong choice
///   made in it.
/// * Speed, 120: full marks with half the clock left, less in proportion.
/// * Air, 80: the share of air left.
///
/// Speed and air only count for a team that gets out. Accuracy is worth more
/// than speed, so it never pays to guess.
class Score {
  const Score._({
    required this.escape,
    required this.rooms,
    required this.accuracy,
    required this.speed,
    required this.air,
  });

  /// [wrongByRoom] holds the wrong choices made in each secured incident room.
  factory Score.of({
    required bool escaped,
    required List<int> wrongByRoom,
    required double secondsLeft,
    required double secondsAllowed,
    required double air,
  }) => Score._(
    escape: escaped ? maxEscape : 0,
    rooms: wrongByRoom.length * _perRoom,
    accuracy: [
      for (final wrong in wrongByRoom)
        math.max(0, _perRoom - wrong * _perWrongChoice),
    ].fold(0, (sum, points) => sum + points),
    speed: escaped
        ? (maxSpeed * (secondsLeft / (secondsAllowed / 2)).clamp(0, 1)).round()
        : 0,
    air: escaped ? (maxAir * (air / fullAir).clamp(0, 1)).round() : 0,
  );

  static const maxEscape = 200;
  static const maxRooms = 300;
  static const maxAccuracy = 300;
  static const maxSpeed = 120;
  static const maxAir = 80;
  static const _perRoom = 100;
  static const _perWrongChoice = 40;

  final int escape;
  final int rooms;
  final int accuracy;
  final int speed;
  final int air;

  int get total => escape + rooms + accuracy + speed + air;

  String get grade => switch (total) {
    >= 900 => 'S',
    >= 800 => 'A',
    >= 650 => 'B',
    >= 450 => 'C',
    _ => 'D',
  };
}
