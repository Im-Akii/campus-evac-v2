import 'layout.dart';

/// The three levels. Each opens more of the same campus.
enum Level {
  lockdown(
    'Lockdown',
    seconds: 420,
    smokeSpeed: 0.75,
    wrongChoiceSmoke: 20,
    extraDecoys: 0,
    autoHintSeconds: 25,
    isReady: true,
  ),
  blackout(
    'Blackout',
    seconds: 540,
    smokeSpeed: 1,
    wrongChoiceSmoke: 30,
    extraDecoys: 1,
  ),
  fightBack(
    'The hacker fights back',
    seconds: 720,
    smokeSpeed: 1,
    wrongChoiceSmoke: 35,
    extraDecoys: 2,
    hintLimit: 3,
  );

  const Level(
    this.label, {
    required this.seconds,
    required this.smokeSpeed,
    required this.wrongChoiceSmoke,
    required this.extraDecoys,
    this.autoHintSeconds,
    this.hintLimit,
    this.isReady = false,
  });

  final String label;

  /// Whether players can pick it. An unfinished level stays hidden.
  final bool isReady;

  /// Time on the clock, which starts when the tutorial door opens.
  final double seconds;

  /// How fast the smoke's own clock runs next to the real one.
  final double smokeSpeed;

  /// Seconds a wrong choice adds to the smoke's clock.
  final double wrongChoiceSmoke;

  /// Harmless items added to each incident.
  final int extraDecoys;

  /// Seconds without progress before a hint appears by itself. Null means the
  /// players have to ask.
  final double? autoHintSeconds;

  /// How many hints a team may ask for in one game. Null means no limit.
  final int? hintLimit;

  int get number => index + 1;

  /// The levels players can pick.
  static List<Level> get playable => [
    for (final level in values)
      if (level.isReady) level,
  ];

  /// Whether [room] is part of this level. What is not stays locked.
  bool opens(RoomId room) => switch (this) {
    lockdown => _groundFloor.contains(room),
    blackout =>
      roomById(room).floor == 1 || room.isStairs || lockdown.opens(room),
    fightBack => true,
  };

  Set<RoomId> get openRooms => {
    for (final room in RoomId.values)
      if (opens(room)) room,
  };

  /// Whether [door] leads from one part of this level to another.
  bool uses(Door door) => opens(door.from) && opens(door.to);
}

const _groundFloor = {
  RoomId.foyer,
  RoomId.westCorridor,
  RoomId.eastCorridor,
  RoomId.library,
  RoomId.lab,
  RoomId.cafeteria,
  RoomId.yard,
};
