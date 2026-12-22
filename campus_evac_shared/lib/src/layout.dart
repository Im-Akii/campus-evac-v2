/// The campus map as plain data. One unit is one metre.
/// `x` grows to the east and `z` grows to the south.
library;

const double wallThickness = 0.3;
const double wallHeight = 3.4;
const double doorWidth = 2.0;
const double doorHeight = 2.5;

enum RoomId {
  foyer('Foyer'),
  library('Library'),
  lab('Computer Lab'),
  cafeteria('Cafeteria'),
  yard('Assembly Yard');

  const RoomId(this.label);
  final String label;
}

enum DoorId {
  /// Open from the start, so the evacuee can walk before any puzzle.
  foyerLibrary,
  libraryLab,
  labCafeteria,
  cafeteriaYard,
}

/// An axis-aligned rectangle on the floor.
class Rect2 {
  const Rect2(this.minX, this.minZ, this.maxX, this.maxZ);

  final double minX;
  final double minZ;
  final double maxX;
  final double maxZ;

  double get centerX => (minX + maxX) / 2;
  double get centerZ => (minZ + maxZ) / 2;
  double get width => maxX - minX;
  double get depth => maxZ - minZ;

  bool contains(double x, double z) =>
      x >= minX && x <= maxX && z >= minZ && z <= maxZ;

  /// Whether a circle on the floor overlaps this rectangle.
  bool overlapsCircle(double x, double z, double radius) {
    final dx = x - x.clamp(minX, maxX);
    final dz = z - z.clamp(minZ, maxZ);
    return dx * dx + dz * dz < radius * radius;
  }
}

class Room {
  const Room(this.id, this.bounds);
  final RoomId id;
  final Rect2 bounds;
}

const List<Room> rooms = [
  Room(RoomId.foyer, Rect2(-4, 6, 4, 14)),
  Room(RoomId.library, Rect2(-7, -6, 7, 6)),
  Room(RoomId.lab, Rect2(7, -6, 19, 6)),
  Room(RoomId.cafeteria, Rect2(7, -18, 19, -6)),
  Room(RoomId.yard, Rect2(-7, -18, 7, -6)),
];

Room roomById(RoomId id) => rooms.firstWhere((room) => room.id == id);

/// The room holding a point, or null outside the campus.
RoomId? roomAt(double x, double z) {
  for (final room in rooms) {
    if (room.bounds.contains(x, z)) return room.id;
  }
  return null;
}

class Door {
  const Door(
    this.id, {
    required this.x,
    required this.z,
    required this.alongX,
    required this.from,
    required this.to,
  });

  final DoorId id;
  final double x;
  final double z;

  /// True when the doorway runs east-west, in a wall of constant `z`.
  final bool alongX;
  final RoomId from;
  final RoomId to;

  Rect2 get bounds => alongX
      ? Rect2(
          x - doorWidth / 2,
          z - wallThickness / 2,
          x + doorWidth / 2,
          z + wallThickness / 2,
        )
      : Rect2(
          x - wallThickness / 2,
          z - doorWidth / 2,
          x + wallThickness / 2,
          z + doorWidth / 2,
        );
}

const List<Door> doors = [
  Door(
    DoorId.foyerLibrary,
    x: 0,
    z: 6,
    alongX: true,
    from: RoomId.foyer,
    to: RoomId.library,
  ),
  Door(
    DoorId.libraryLab,
    x: 7,
    z: 0,
    alongX: false,
    from: RoomId.library,
    to: RoomId.lab,
  ),
  Door(
    DoorId.labCafeteria,
    x: 13,
    z: -6,
    alongX: true,
    from: RoomId.lab,
    to: RoomId.cafeteria,
  ),
  Door(
    DoorId.cafeteriaYard,
    x: 7,
    z: -12,
    alongX: false,
    from: RoomId.cafeteria,
    to: RoomId.yard,
  ),
];

Door doorById(DoorId id) => doors.firstWhere((door) => door.id == id);

/// Solid wall pieces, already split around the doorways.
final List<Rect2> walls = _buildWalls();

List<Rect2> _buildWalls() {
  const half = wallThickness / 2;
  final out = <Rect2>[];

  void alongX(
    double z,
    double from,
    double to, [
    List<double> gaps = const [],
  ]) {
    var start = from - half;
    for (final gap in gaps) {
      out.add(Rect2(start, z - half, gap - doorWidth / 2, z + half));
      start = gap + doorWidth / 2;
    }
    out.add(Rect2(start, z - half, to + half, z + half));
  }

  // These stop at the face of the east-west walls so no two pieces overlap.
  void alongZ(
    double x,
    double from,
    double to, [
    List<double> gaps = const [],
  ]) {
    var start = from + half;
    for (final gap in gaps) {
      out.add(Rect2(x - half, start, x + half, gap - doorWidth / 2));
      start = gap + doorWidth / 2;
    }
    out.add(Rect2(x - half, start, x + half, to - half));
  }

  alongX(14, -4, 4);
  alongX(6, -7, 19, [0]);
  alongX(-6, -7, 19, [13]);
  alongX(-18, -7, 19);
  alongZ(-4, 6, 14);
  alongZ(4, 6, 14);
  alongZ(-7, -6, 6);
  alongZ(-7, -18, -6);
  alongZ(7, -6, 6, [0]);
  alongZ(7, -18, -6, [-12]);
  alongZ(19, -6, 6);
  alongZ(19, -18, -6);
  return out;
}

enum FurnitureKind { shelf, desk, table, counter, planter, terminal }

class Furniture {
  const Furniture(this.kind, this.bounds, this.height);
  final FurnitureKind kind;
  final Rect2 bounds;
  final double height;
}

const List<Furniture> furniture = [
  // Foyer
  Furniture(FurnitureKind.counter, Rect2(-3.6, 10, -2.4, 13), 1.1),
  Furniture(FurnitureKind.planter, Rect2(2.8, 12.6, 3.6, 13.4), 1.0),
  // Library
  Furniture(FurnitureKind.shelf, Rect2(-6, -5.2, -2, -4.6), 2.3),
  Furniture(FurnitureKind.shelf, Rect2(-6, -2.8, -2, -2.2), 2.3),
  Furniture(FurnitureKind.shelf, Rect2(-6, -0.4, -2, 0.2), 2.3),
  Furniture(FurnitureKind.table, Rect2(-5.4, 2.6, -2.8, 4.0), 0.75),
  Furniture(FurnitureKind.terminal, Rect2(1.2, -5.7, 3.2, -4.9), 1.0),
  // Computer lab
  Furniture(FurnitureKind.desk, Rect2(9, 2.6, 11, 3.6), 0.75),
  Furniture(FurnitureKind.desk, Rect2(14.6, 2.6, 16.6, 3.6), 0.75),
  Furniture(FurnitureKind.desk, Rect2(9, -3.4, 11, -2.4), 0.75),
  Furniture(FurnitureKind.desk, Rect2(14.6, -3.4, 16.6, -2.4), 0.75),
  Furniture(FurnitureKind.terminal, Rect2(18, -1, 18.8, 1), 1.0),
  // Cafeteria
  Furniture(FurnitureKind.counter, Rect2(17.4, -16, 18.4, -9), 1.1),
  Furniture(FurnitureKind.table, Rect2(13.2, -11.2, 15, -9.8), 0.75),
  Furniture(FurnitureKind.table, Rect2(13.2, -15.6, 15, -14.2), 0.75),
  Furniture(FurnitureKind.terminal, Rect2(7.4, -15.6, 8.2, -14), 1.0),
  // Yard
  Furniture(FurnitureKind.planter, Rect2(2, -8.4, 3.4, -7), 0.8),
  Furniture(FurnitureKind.planter, Rect2(2, -17, 3.4, -15.6), 0.8),
];

/// Where the evacuee stands to use a room's puzzle screen.
class Terminal {
  const Terminal(this.room, this.x, this.z, this.opens);
  final RoomId room;
  final double x;
  final double z;

  /// The door that unlocks when this room's puzzle is solved.
  final DoorId opens;
}

const double terminalReach = 2.2;

const List<Terminal> terminals = [
  Terminal(RoomId.library, 2.2, -4.4, DoorId.libraryLab),
  Terminal(RoomId.lab, 17.5, 0, DoorId.labCafeteria),
  Terminal(RoomId.cafeteria, 8.7, -14.8, DoorId.cafeteriaYard),
];

Terminal? terminalIn(RoomId room) {
  for (final terminal in terminals) {
    if (terminal.room == room) return terminal;
  }
  return null;
}

bool isAtTerminal(RoomId room, double x, double z) {
  final terminal = terminalIn(room);
  if (terminal == null) return false;
  final dx = x - terminal.x;
  final dz = z - terminal.z;
  return dx * dx + dz * dz <= terminalReach * terminalReach;
}

/// The evacuee starts at the south end of the foyer, facing north.
const double spawnX = 0;
const double spawnZ = 12;

/// Reaching this circle ends the game with an escape.
const double assemblyX = -4;
const double assemblyZ = -12;
const double assemblyRadius = 1.6;

bool isAtAssemblyPoint(double x, double z) {
  final dx = x - assemblyX;
  final dz = z - assemblyZ;
  return dx * dx + dz * dz <= assemblyRadius * assemblyRadius;
}
