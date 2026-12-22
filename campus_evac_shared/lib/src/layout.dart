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
  foyerLibrary,
  libraryLab,
  labCafeteria,
  cafeteriaYard,

  /// The emergency gate across the yard, the last thing in the way.
  yardGate,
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
  Door(
    DoorId.yardGate,
    x: 0,
    z: -12,
    alongX: false,
    from: RoomId.yard,
    to: RoomId.yard,
  ),
];

Door doorById(DoorId id) => doors.firstWhere((door) => door.id == id);

/// The door out of [room] on the way to the exit. In the yard, the gate.
Door exitOf(RoomId room) => doors.firstWhere((door) => door.from == room);

/// The next door between somebody in [from] and [to], or null when they are
/// in the same room. The rooms form a line, so there is only one way.
Door? doorTowards(RoomId from, RoomId to) {
  if (from == to) return null;
  return to.index > from.index ? doors[from.index] : doors[from.index - 1];
}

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
  alongX(-18, 7, 19);
  alongZ(-4, 6, 14);
  alongZ(4, 6, 14);
  alongZ(-7, -6, 6);
  alongZ(7, -6, 6, [0]);
  alongZ(7, -18, -6, [-12]);
  alongZ(19, -6, 6);
  alongZ(19, -18, -6);
  return out;
}

/// The low walls round the open sides of the yard.
const List<Rect2> yardWalls = [
  Rect2(-7.15, -18.15, 6.85, -17.85),
  Rect2(-7.15, -17.85, -6.85, -6.15),
];

const double yardWallHeight = 1.1;

/// The railings across the yard, either side of the gate.
const List<Rect2> fences = [
  Rect2(-0.06, -17.85, 0.06, -13),
  Rect2(-0.06, -11, 0.06, -6.15),
];

const double fenceHeight = 2.2;

enum FurnitureKind {
  shelf,

  /// A computer desk, used from its west side.
  desk,

  /// The library's long desk, used from its south side.
  mailDesk,
  table,
  chair,
  counter,
  planter,

  /// The badge terminal, used from its east side.
  kiosk,
  serverRack,
  gatePost,
}

enum Side { north, east, south, west }

class Furniture {
  const Furniture(
    this.kind,
    this.bounds,
    this.height, {
    this.back = Side.north,
  });

  final FurnitureKind kind;
  final Rect2 bounds;
  final double height;

  /// The side a chair's backrest is on.
  final Side back;
}

const List<Furniture> furniture = [
  // Foyer
  Furniture(FurnitureKind.counter, Rect2(-3.7, 8.3, -1.5, 9.2), 1.05),
  Furniture(FurnitureKind.planter, Rect2(2.9, 12.7, 3.6, 13.4), 0.6),
  Furniture(FurnitureKind.planter, Rect2(-3.6, 12.7, -2.9, 13.4), 0.6),
  // Library
  Furniture(FurnitureKind.shelf, Rect2(-6, -5.2, -2, -4.6), 2.3),
  Furniture(FurnitureKind.shelf, Rect2(-6, -2.8, -2, -2.2), 2.3),
  Furniture(FurnitureKind.shelf, Rect2(-6, -0.4, -2, 0.2), 2.3),
  Furniture(FurnitureKind.shelf, Rect2(2.6, 5.2, 6.4, 5.8), 2.3),
  Furniture(FurnitureKind.table, Rect2(-5.4, 2.6, -2.8, 4.0), 0.75),
  Furniture(
    FurnitureKind.chair,
    Rect2(-4.3, 4.0, -3.85, 4.45),
    0.9,
    back: Side.south,
  ),
  Furniture(FurnitureKind.chair, Rect2(-4.3, 2.15, -3.85, 2.6), 0.9),
  Furniture(FurnitureKind.mailDesk, Rect2(0.4, -5.75, 4.0, -4.95), 0.78),
  Furniture(
    FurnitureKind.chair,
    Rect2(0.75, -5.0, 1.2, -4.55),
    0.9,
    back: Side.south,
  ),
  Furniture(
    FurnitureKind.chair,
    Rect2(3.2, -5.0, 3.65, -4.55),
    0.9,
    back: Side.south,
  ),
  Furniture(FurnitureKind.planter, Rect2(5.9, -5.6, 6.5, -5.0), 0.6),
  // Computer lab
  Furniture(FurnitureKind.desk, Rect2(11.2, -3.9, 12.1, -2.1), 0.75),
  Furniture(FurnitureKind.desk, Rect2(11.2, 2.1, 12.1, 3.9), 0.75),
  Furniture(FurnitureKind.desk, Rect2(16.2, -3.9, 17.1, -2.1), 0.75),
  Furniture(FurnitureKind.desk, Rect2(16.2, 2.1, 17.1, 3.9), 0.75),
  // Pushed to the far end of each desk, so the way to the screen is clear.
  Furniture(
    FurnitureKind.chair,
    Rect2(10.7, -3.85, 11.15, -3.4),
    0.9,
    back: Side.west,
  ),
  Furniture(
    FurnitureKind.chair,
    Rect2(10.7, 3.4, 11.15, 3.85),
    0.9,
    back: Side.west,
  ),
  Furniture(
    FurnitureKind.chair,
    Rect2(15.7, -3.85, 16.15, -3.4),
    0.9,
    back: Side.west,
  ),
  Furniture(
    FurnitureKind.chair,
    Rect2(15.7, 3.4, 16.15, 3.85),
    0.9,
    back: Side.west,
  ),
  Furniture(FurnitureKind.serverRack, Rect2(18.1, -0.5, 18.8, 0.5), 2.1),
  // Cafeteria
  Furniture(FurnitureKind.counter, Rect2(17.4, -16, 18.4, -9), 1.1),
  Furniture(FurnitureKind.table, Rect2(14.4, -11.4, 16, -10), 0.75),
  Furniture(FurnitureKind.table, Rect2(14.4, -15.4, 16, -14), 0.75),
  Furniture(FurnitureKind.table, Rect2(8.4, -8.6, 10, -7.2), 0.75),
  Furniture(
    FurnitureKind.chair,
    Rect2(14, -10.95, 14.45, -10.5),
    0.9,
    back: Side.west,
  ),
  Furniture(
    FurnitureKind.chair,
    Rect2(15.95, -10.95, 16.4, -10.5),
    0.9,
    back: Side.east,
  ),
  Furniture(
    FurnitureKind.chair,
    Rect2(14, -14.95, 14.45, -14.5),
    0.9,
    back: Side.west,
  ),
  Furniture(
    FurnitureKind.chair,
    Rect2(15.95, -14.95, 16.4, -14.5),
    0.9,
    back: Side.east,
  ),
  Furniture(
    FurnitureKind.chair,
    Rect2(8, -8.1, 8.45, -7.65),
    0.9,
    back: Side.west,
  ),
  Furniture(FurnitureKind.kiosk, Rect2(7.3, -15.4, 7.9, -14.4), 1.0),
  // Yard
  Furniture(FurnitureKind.gatePost, Rect2(0.3, -10.6, 0.7, -10.2), 1.25),
  Furniture(FurnitureKind.planter, Rect2(3.4, -8.4, 4.4, -7.4), 0.6),
  Furniture(FurnitureKind.planter, Rect2(3.4, -16.8, 4.4, -15.8), 0.6),
  Furniture(FurnitureKind.planter, Rect2(-6, -8.2, -5, -7.2), 0.6),
  Furniture(FurnitureKind.planter, Rect2(-6, -17, -5, -16), 0.6),
];

/// Everything that always blocks the way. Doors come on top of these.
final List<Rect2> solids = [
  ...walls,
  ...yardWalls,
  ...fences,
  for (final item in furniture) item.bounds,
];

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
