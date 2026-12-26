import 'layout.dart';

/// Seconds a wrong choice costs where there is no smoke to come closer.
const double outdoorPenalty = 30;

/// What the players read after they fell for the hacker's fake message. The app
/// recognises it by this title.
const String fakeMessageTitle = 'That message was a fake';

/// The three levels, on different parts of the same campus.
enum Level {
  lockdown(
    'Lockdown',
    incidents: 3,
    seconds: 420,
    smokeSpeed: 0.75,
    wrongChoiceSmoke: 20,
    extraDecoys: 0,
    autoHintSeconds: 25,
    isReady: true,
  ),
  blackout(
    'Blackout',
    incidents: 4,
    seconds: 540,
    smokeSpeed: 1,
    wrongChoiceSmoke: 30,
    extraDecoys: 1,
    isReady: true,
  ),
  fightBack(
    'Fight Back',
    incidents: 4,
    seconds: 600,
    smokeSpeed: 1,
    wrongChoiceSmoke: 35,
    extraDecoys: 2,
    hintLimit: 3,
    isReady: true,
  );

  const Level(
    this.label, {
    required this.incidents,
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

  /// How many incidents the team has to secure.
  final int incidents;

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

  /// Whether the power is out: dark, with one zone lit at a time.
  bool get hasBlackout => this == blackout;

  /// Whether the hacker plays tricks, and the way out leads across the grounds.
  bool get hasHacker => this == fightBack;

  /// Where the assembly point is.
  RoomId get exitRoom => hasHacker ? RoomId.gate : RoomId.yard;
  double get assemblyZ => hasHacker ? farAssemblyZ : courtyardAssemblyZ;

  /// Whether somebody who stands here has escaped.
  bool isOut(double x, double z) {
    final dx = x - assemblyX;
    final dz = z - assemblyZ;
    return dx * dx + dz * dz <= assemblyRadius * assemblyRadius;
  }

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
    fightBack => _grounds.contains(room) || lockdown.opens(room),
  };

  Set<RoomId> get openRooms => {
    for (final room in RoomId.values)
      if (opens(room)) room,
  };

  /// Whether [door] leads from one part of this level to another.
  bool uses(Door door) => opens(door.from) && opens(door.to);
}

const _grounds = {RoomId.gym, RoomId.field, RoomId.gate};

const _groundFloor = {
  RoomId.foyer,
  RoomId.westCorridor,
  RoomId.eastCorridor,
  RoomId.library,
  RoomId.lab,
  RoomId.cafeteria,
  RoomId.yard,
};
