/// The campus map as plain data. One unit is one metre.
/// `x` grows to the east and `z` grows to the south. Floor 0 is the ground,
/// and floor 1 is upstairs.
library;

import 'dart:math' as math;

const double wallThickness = 0.3;
const double wallHeight = 3.4;
const double doorWidth = 2.0;
const double doorHeight = 2.5;

/// From one floor to the next.
const double storeyHeight = 3.8;

/// How high the sports hall is inside.
const double gymHeight = 6;

enum RoomId {
  foyer('Main Hall'),
  library('Library'),
  lab('Computer Lab'),
  cafeteria('Cafeteria'),
  yard('Courtyard'),
  westCorridor('West Corridor'),
  eastCorridor('East Corridor'),
  westStairs('West Stairs'),
  eastStairs('East Stairs'),
  upperHall('Upper Hall'),
  upperWest('Upper West Corridor'),
  upperEast('Upper East Corridor'),
  staffRoom('Staff Room'),
  classroomA('Classroom 2-1'),
  broadcast('Broadcast Room'),
  classroomB('Classroom 2-2'),
  serverRoom('Server Room'),
  gym('Gym'),
  field('Sports Field'),
  gate('Main Gate');

  const RoomId(this.label);
  final String label;

  bool get isOutdoors => this == yard || this == field || this == gate;
  bool get isStairs => this == westStairs || this == eastStairs;
  bool get isCorridor =>
      this == westCorridor ||
      this == eastCorridor ||
      this == upperWest ||
      this == upperEast ||
      this == upperHall;
}

enum DoorId {
  hallWest,
  hallEast,
  library,
  lab,
  cafeteria,
  westStairs,
  eastStairs,

  /// The way out of the building.
  front,
  upperWestStairs,
  upperEastStairs,
  upperHallWest,
  upperHallEast,
  staffRoom,
  classroomA,
  broadcast,
  classroomB,
  serverRoom,
  gym,
  fieldGate,
  mainGate,
}

enum DoorKind {
  room,

  /// Across a corridor. It keeps smoke back while it is closed.
  fire,
  stairs,

  /// Railings that can be looked through.
  gate,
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
  const Room(this.id, this.bounds, {this.floor = 0});
  final RoomId id;
  final Rect2 bounds;

  /// The staircases reach both floors, and count as floor 0 here.
  final int floor;

  bool isOn(int floor) => id.isStairs || this.floor == floor;

  double get bottom => floor * storeyHeight;
  double get top => id.isStairs
      ? storeyHeight + wallHeight
      : id == RoomId.gym
      ? gymHeight
      : bottom + wallHeight;
}

const List<Room> rooms = [
  Room(RoomId.foyer, Rect2(-6, 0, 6, 14)),
  Room(RoomId.library, Rect2(-24, -10, -8, 0)),
  Room(RoomId.lab, Rect2(-8, -10, 6, 0)),
  Room(RoomId.cafeteria, Rect2(6, -10, 24, 0)),
  Room(RoomId.yard, Rect2(-16, 14, 16, 30)),
  Room(RoomId.westCorridor, Rect2(-30, 0, -6, 4)),
  Room(RoomId.eastCorridor, Rect2(6, 0, 30, 4)),
  Room(RoomId.westStairs, Rect2(-30, -10, -24, 0)),
  Room(RoomId.eastStairs, Rect2(24, -10, 30, 0)),
  Room(RoomId.upperHall, Rect2(-6, 0, 6, 4), floor: 1),
  Room(RoomId.upperWest, Rect2(-30, 0, -6, 4), floor: 1),
  Room(RoomId.upperEast, Rect2(6, 0, 30, 4), floor: 1),
  Room(RoomId.staffRoom, Rect2(-24, -10, -12, 0), floor: 1),
  Room(RoomId.classroomA, Rect2(-12, -10, -3, 0), floor: 1),
  Room(RoomId.broadcast, Rect2(-3, -10, 6, 0), floor: 1),
  Room(RoomId.classroomB, Rect2(6, -10, 14, 0), floor: 1),
  Room(RoomId.serverRoom, Rect2(14, -10, 24, 0), floor: 1),
  Room(RoomId.gym, Rect2(-36, 10, -16, 30)),
  Room(RoomId.field, Rect2(-36, 30, 36, 74)),
  Room(RoomId.gate, Rect2(-8, 74, 8, 84)),
];

final Map<RoomId, Room> _roomsById = {for (final room in rooms) room.id: room};

Room roomById(RoomId id) => _roomsById[id]!;

/// The room holding a point, or null outside the campus.
RoomId? roomAt(double x, double z, [int floor = 0]) {
  for (final room in rooms) {
    if (room.isOn(floor) && room.bounds.contains(x, z)) return room.id;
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
    this.kind = DoorKind.room,
    this.floor = 0,
  });

  final DoorId id;
  final double x;
  final double z;

  /// True when the doorway runs east-west, in a wall of constant `z`.
  final bool alongX;

  /// The side nearer to the main hall.
  final RoomId from;
  final RoomId to;
  final DoorKind kind;
  final int floor;

  double get bottom => floor * storeyHeight;

  bool joins(RoomId room) => from == room || to == room;
  RoomId across(RoomId room) => room == from ? to : from;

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
    DoorId.hallWest,
    x: -6,
    z: 2,
    alongX: false,
    from: RoomId.foyer,
    to: RoomId.westCorridor,
    kind: DoorKind.fire,
  ),
  Door(
    DoorId.hallEast,
    x: 6,
    z: 2,
    alongX: false,
    from: RoomId.foyer,
    to: RoomId.eastCorridor,
    kind: DoorKind.fire,
  ),
  Door(
    DoorId.library,
    x: -16,
    z: 0,
    alongX: true,
    from: RoomId.westCorridor,
    to: RoomId.library,
  ),
  Door(
    DoorId.lab,
    x: 0,
    z: 0,
    alongX: true,
    from: RoomId.foyer,
    to: RoomId.lab,
  ),
  Door(
    DoorId.cafeteria,
    x: 15,
    z: 0,
    alongX: true,
    from: RoomId.eastCorridor,
    to: RoomId.cafeteria,
  ),
  Door(
    DoorId.westStairs,
    x: -28.5,
    z: 0,
    alongX: true,
    from: RoomId.westCorridor,
    to: RoomId.westStairs,
    kind: DoorKind.stairs,
  ),
  Door(
    DoorId.eastStairs,
    x: 28.5,
    z: 0,
    alongX: true,
    from: RoomId.eastCorridor,
    to: RoomId.eastStairs,
    kind: DoorKind.stairs,
  ),
  Door(
    DoorId.front,
    x: 0,
    z: 14,
    alongX: true,
    from: RoomId.foyer,
    to: RoomId.yard,
  ),
  Door(
    DoorId.upperWestStairs,
    x: -25.5,
    z: 0,
    alongX: true,
    from: RoomId.westStairs,
    to: RoomId.upperWest,
    kind: DoorKind.stairs,
    floor: 1,
  ),
  Door(
    DoorId.upperEastStairs,
    x: 25.5,
    z: 0,
    alongX: true,
    from: RoomId.eastStairs,
    to: RoomId.upperEast,
    kind: DoorKind.stairs,
    floor: 1,
  ),
  Door(
    DoorId.upperHallWest,
    x: -6,
    z: 2,
    alongX: false,
    from: RoomId.upperWest,
    to: RoomId.upperHall,
    kind: DoorKind.fire,
    floor: 1,
  ),
  Door(
    DoorId.upperHallEast,
    x: 6,
    z: 2,
    alongX: false,
    from: RoomId.upperEast,
    to: RoomId.upperHall,
    kind: DoorKind.fire,
    floor: 1,
  ),
  Door(
    DoorId.staffRoom,
    x: -18,
    z: 0,
    alongX: true,
    from: RoomId.upperWest,
    to: RoomId.staffRoom,
    floor: 1,
  ),
  Door(
    DoorId.classroomA,
    x: -9,
    z: 0,
    alongX: true,
    from: RoomId.upperWest,
    to: RoomId.classroomA,
    floor: 1,
  ),
  Door(
    DoorId.broadcast,
    x: 0,
    z: 0,
    alongX: true,
    from: RoomId.upperHall,
    to: RoomId.broadcast,
    floor: 1,
  ),
  Door(
    DoorId.classroomB,
    x: 10,
    z: 0,
    alongX: true,
    from: RoomId.upperEast,
    to: RoomId.classroomB,
    floor: 1,
  ),
  Door(
    DoorId.serverRoom,
    x: 19,
    z: 0,
    alongX: true,
    from: RoomId.upperEast,
    to: RoomId.serverRoom,
    floor: 1,
  ),
  Door(
    DoorId.gym,
    x: -16,
    z: 22,
    alongX: false,
    from: RoomId.yard,
    to: RoomId.gym,
  ),
  Door(
    DoorId.fieldGate,
    x: 0,
    z: 30,
    alongX: true,
    from: RoomId.yard,
    to: RoomId.field,
    kind: DoorKind.gate,
  ),
  Door(
    DoorId.mainGate,
    x: 0,
    z: 74,
    alongX: true,
    from: RoomId.field,
    to: RoomId.gate,
    kind: DoorKind.gate,
  ),
];

final Map<DoorId, Door> _doorsById = {for (final door in doors) door.id: door};

Door doorById(DoorId id) => _doorsById[id]!;

/// The doors of each room.
final Map<RoomId, List<Door>> doorsOf = {
  for (final room in RoomId.values)
    room: [
      for (final door in doors)
        if (door.joins(room)) door,
    ],
};

/// The doors to go through between two rooms, by the shortest walk, or null
/// when there is no way. [usable] can rule doors out.
List<Door>? routeBetween(
  RoomId from,
  RoomId to, {
  bool Function(Door door)? usable,
  double? x,
  double? z,
}) {
  if (from == to) return const [];
  // The shortest way found so far to each door, starting on foot at x, z.
  final cost = <DoorId, double>{};
  final before = <DoorId, Door?>{};
  final reaches = <DoorId, RoomId>{};
  final done = <DoorId>{};
  void look(RoomId room, double atX, double atZ, double so, Door? last) {
    for (final door in doorsOf[room]!) {
      if (door.id == last?.id || !(usable?.call(door) ?? true)) continue;
      final length = so + _walk(room, atX, atZ, door);
      if (length >= (cost[door.id] ?? double.infinity)) continue;
      cost[door.id] = length;
      before[door.id] = last;
      reaches[door.id] = door.across(room);
    }
  }

  final start = roomById(from).bounds;
  look(from, x ?? start.centerX, z ?? start.centerZ, 0, null);
  while (true) {
    Door? next;
    for (final id in cost.keys) {
      if (done.contains(id)) continue;
      if (next == null || cost[id]! < cost[next.id]!) next = doorById(id);
    }
    if (next == null) return null;
    done.add(next.id);
    if (reaches[next.id] == to) {
      final way = <Door>[];
      for (Door? door = next; door != null; door = before[door.id]) {
        way.add(door);
      }
      return way.reversed.toList();
    }
    look(reaches[next.id]!, next.x, next.z, cost[next.id]!, next);
  }
}

/// Whether [door] is no part of a staircase other than [stairs], the one the
/// warden chose. Somebody who is on the other one already may go on there.
bool isByStairs(Door door, RoomId? stairs, {required RoomId from}) {
  if (stairs == null || from.isStairs) return true;
  final onStairs = door.from.isStairs || door.to.isStairs;
  return !onStairs || door.joins(stairs);
}

/// How far it is through [room] to [door]. A staircase is up and down again.
double _walk(RoomId room, double x, double z, Door door) {
  final dx = door.x - x;
  final dz = door.z - z;
  final straight = math.sqrt(dx * dx + dz * dz);
  return room.isStairs ? straight + 17 : straight;
}

/// The next door between somebody in [from] and [to], or null when they are
/// in the same room or there is no way.
Door? doorTowards(
  RoomId from,
  RoomId to, {
  bool Function(Door door)? usable,
  double? x,
  double? z,
}) => routeBetween(from, to, usable: usable, x: x, z: z)?.firstOrNull;

/// Solid wall pieces on each floor, already split around the doorways.
final List<List<Rect2>> walls = [_groundWalls(), _upperWalls()];

/// The walls of the sports hall, which are higher.
final List<Rect2> gymWalls = _gymWalls();

const double _half = wallThickness / 2;

void _alongX(
  List<Rect2> out,
  double z,
  double from,
  double to, [
  List<double> gaps = const [],
]) {
  var start = from - _half;
  for (final gap in gaps) {
    out.add(Rect2(start, z - _half, gap - doorWidth / 2, z + _half));
    start = gap + doorWidth / 2;
  }
  out.add(Rect2(start, z - _half, to + _half, z + _half));
}

/// These stop at the face of the east-west walls so no two pieces overlap.
void _alongZ(
  List<Rect2> out,
  double x,
  double from,
  double to, [
  List<double> gaps = const [],
]) {
  var start = from + _half;
  for (final gap in gaps) {
    out.add(Rect2(x - _half, start, x + _half, gap - doorWidth / 2));
    start = gap + doorWidth / 2;
  }
  out.add(Rect2(x - _half, start, x + _half, to - _half));
}

List<Rect2> _groundWalls() {
  final out = <Rect2>[];
  _alongX(out, -10, -30, 30);
  _alongX(out, 0, -29.7, 29.7, [-28.5, -16, 0, 15, 28.5]);
  // Up to the walls of the main hall, not into them.
  _alongX(out, 4, -30, -6.3);
  _alongX(out, 4, 6.3, 30);
  _alongX(out, 14, -6, 6, [0]);
  for (final x in const [-30.0, 30.0]) {
    _alongZ(out, x, -10, 4);
  }
  for (final x in const [-24.0, -8.0, 6.0, 24.0]) {
    _alongZ(out, x, -10, 0);
  }
  for (final x in const [-6.0, 6.0]) {
    _alongZ(out, x, 0, 14, [2]);
  }
  return out;
}

List<Rect2> _upperWalls() {
  final out = <Rect2>[];
  _alongX(out, -10, -30, 30);
  _alongX(out, 0, -29.7, 29.7, [-25.5, -18, -9, 0, 10, 19, 25.5]);
  _alongX(out, 4, -30, 30);
  for (final x in const [-30.0, 30.0]) {
    _alongZ(out, x, -10, 4);
  }
  for (final x in const [-24.0, -12.0, -3.0, 6.0, 14.0, 24.0]) {
    _alongZ(out, x, -10, 0);
  }
  for (final x in const [-6.0, 6.0]) {
    _alongZ(out, x, 0, 4, [2]);
  }
  return out;
}

List<Rect2> _gymWalls() {
  final out = <Rect2>[];
  _alongX(out, 10, -36, -16);
  _alongX(out, 30, -36, -16);
  _alongZ(out, -36, 10, 30);
  _alongZ(out, -16, 10, 30, [22]);
  return out;
}

/// The low walls round the courtyard.
const List<Rect2> yardWalls = [
  Rect2(-15.85, 13.85, -6.15, 14.15),
  Rect2(6.15, 13.85, 16.15, 14.15),
  Rect2(15.85, 14.15, 16.15, 29.85),
];

const double yardWallHeight = 1.1;

/// The railings round the grounds, either side of the gates.
const List<Rect2> fences = [
  Rect2(-15.85, 29.94, -1, 30.06),
  Rect2(1, 29.94, 36, 30.06),
  Rect2(-36.06, 30.15, -35.94, 74),
  Rect2(35.94, 30, 36.06, 74),
  Rect2(-36, 73.94, -1, 74.06),
  Rect2(1, 73.94, 36, 74.06),
  Rect2(-8.06, 74.06, -7.94, 84),
  Rect2(7.94, 74.06, 8.06, 84),
  Rect2(-8, 83.94, 8, 84.06),
];

const double fenceHeight = 2.2;

/// The parapets between the two flights of each staircase.
const List<Rect2> stairRails = [
  Rect2(-27.1, -7.5, -26.9, -0.15),
  Rect2(26.9, -7.5, 27.1, -0.15),
];

enum FurnitureKind {
  shelf,

  /// A computer desk, used from its south side.
  desk,

  /// The library's long desk, used from its south side.
  mailDesk,
  table,
  chair,
  counter,

  /// The reception desk in the main hall.
  reception,
  planter,
  bench,
  lockers,
  tree,

  /// The account terminal, used from its east side.
  kiosk,
  serverRack,

  /// The backup drives, set into the wall.
  driveRack,

  /// The mixing desk in the broadcast room, used from its south side.
  console,

  /// The table with the Wi-Fi scanner in the gym, used from its east side.
  scannerDesk,

  /// A post with a panel on its north side.
  panelPost,
}

enum Side { north, east, south, west }

class Furniture {
  const Furniture(
    this.kind,
    this.bounds,
    this.height, {
    this.back = Side.north,
    this.floor = 0,
  });

  final FurnitureKind kind;
  final Rect2 bounds;
  final double height;

  /// The side a chair's backrest is on, or the wall that lockers stand at.
  final Side back;
  final int floor;
}

const List<double> _rowsA = [-10.8, -8.2, -5.6];
const List<double> _rowsB = [7.2, 9.4, 11.6];
const List<double> _rowsZ = [-7.4, -5.2, -3];

final List<Furniture> furniture = [
  // Main hall
  const Furniture(FurnitureKind.reception, Rect2(-3.7, 8.3, -1.5, 9.2), 1.05),
  const Furniture(FurnitureKind.planter, Rect2(4.9, 12.9, 5.6, 13.6), 0.6),
  const Furniture(FurnitureKind.planter, Rect2(-5.6, 12.9, -4.9, 13.6), 0.6),
  const Furniture(FurnitureKind.bench, Rect2(5.2, 5.4, 5.7, 7.6), 0.45),
  const Furniture(FurnitureKind.bench, Rect2(5.2, 8.6, 5.7, 10.8), 0.45),
  // Corridors
  const Furniture(FurnitureKind.lockers, Rect2(-26.4, 0.15, -18, 0.6), 1.85),
  const Furniture(FurnitureKind.lockers, Rect2(-14, 0.15, -7.2, 0.6), 1.85),
  const Furniture(FurnitureKind.lockers, Rect2(7.2, 0.15, 13, 0.6), 1.85),
  const Furniture(FurnitureKind.lockers, Rect2(17, 0.15, 26.4, 0.6), 1.85),
  // Library
  const Furniture(FurnitureKind.shelf, Rect2(-23, -8.9, -18.4, -8.3), 2.3),
  const Furniture(FurnitureKind.shelf, Rect2(-23, -6.7, -18.4, -6.1), 2.3),
  const Furniture(FurnitureKind.shelf, Rect2(-23, -4.5, -18.4, -3.9), 2.3),
  const Furniture(FurnitureKind.shelf, Rect2(-13.2, -0.8, -9.2, -0.2), 2.3),
  const Furniture(FurnitureKind.table, Rect2(-22, -2.5, -19.4, -1.1), 0.75),
  const Furniture(
    FurnitureKind.chair,
    Rect2(-20.9, -1.1, -20.45, -0.65),
    0.9,
    back: Side.south,
  ),
  const Furniture(FurnitureKind.chair, Rect2(-20.9, -2.95, -20.45, -2.5), 0.9),
  const Furniture(FurnitureKind.table, Rect2(-12.2, -5.2, -9.6, -3.8), 0.75),
  const Furniture(
    FurnitureKind.chair,
    Rect2(-11.1, -3.8, -10.65, -3.35),
    0.9,
    back: Side.south,
  ),
  const Furniture(
    FurnitureKind.mailDesk,
    Rect2(-15.6, -9.75, -12, -8.95),
    0.78,
  ),
  const Furniture(
    FurnitureKind.chair,
    Rect2(-15.25, -9, -14.8, -8.55),
    0.9,
    back: Side.south,
  ),
  const Furniture(
    FurnitureKind.chair,
    Rect2(-12.8, -9, -12.35, -8.55),
    0.9,
    back: Side.south,
  ),
  const Furniture(FurnitureKind.planter, Rect2(-9, -9.6, -8.4, -9), 0.6),
  // Computer lab
  const Furniture(FurnitureKind.desk, Rect2(-5.9, -3.9, -4.1, -3), 0.75),
  const Furniture(FurnitureKind.desk, Rect2(2.1, -3.9, 3.9, -3), 0.75),
  const Furniture(FurnitureKind.desk, Rect2(-5.9, -8.6, -4.1, -7.7), 0.75),
  const Furniture(FurnitureKind.desk, Rect2(2.1, -8.6, 3.9, -7.7), 0.75),
  // Pushed to the far end of each desk, so the way to the screen is clear.
  const Furniture(
    FurnitureKind.chair,
    Rect2(-5.85, -3.05, -5.4, -2.6),
    0.9,
    back: Side.south,
  ),
  const Furniture(
    FurnitureKind.chair,
    Rect2(3.4, -3.05, 3.85, -2.6),
    0.9,
    back: Side.south,
  ),
  const Furniture(
    FurnitureKind.chair,
    Rect2(-5.85, -7.75, -5.4, -7.3),
    0.9,
    back: Side.south,
  ),
  const Furniture(
    FurnitureKind.chair,
    Rect2(3.4, -7.75, 3.85, -7.3),
    0.9,
    back: Side.south,
  ),
  const Furniture(FurnitureKind.serverRack, Rect2(5.1, -6.3, 5.8, -5.3), 2.1),
  // Cafeteria
  const Furniture(FurnitureKind.counter, Rect2(22.2, -8.6, 23.2, -1.6), 1.1),
  const Furniture(FurnitureKind.table, Rect2(9.2, -3.9, 10.8, -2.5), 0.75),
  const Furniture(FurnitureKind.table, Rect2(17.4, -3.9, 19, -2.5), 0.75),
  const Furniture(FurnitureKind.table, Rect2(17.4, -8.1, 19, -6.7), 0.75),
  const Furniture(FurnitureKind.table, Rect2(10.4, -7.6, 12, -6.2), 0.75),
  const Furniture(
    FurnitureKind.chair,
    Rect2(8.8, -3.4, 9.25, -2.95),
    0.9,
    back: Side.west,
  ),
  const Furniture(
    FurnitureKind.chair,
    Rect2(10.75, -3.4, 11.2, -2.95),
    0.9,
    back: Side.east,
  ),
  const Furniture(
    FurnitureKind.chair,
    Rect2(18.95, -3.4, 19.4, -2.95),
    0.9,
    back: Side.east,
  ),
  const Furniture(
    FurnitureKind.chair,
    Rect2(17, -7.6, 17.45, -7.15),
    0.9,
    back: Side.west,
  ),
  const Furniture(
    FurnitureKind.chair,
    Rect2(18.95, -7.6, 19.4, -7.15),
    0.9,
    back: Side.east,
  ),
  const Furniture(
    FurnitureKind.chair,
    Rect2(11.95, -7.1, 12.4, -6.65),
    0.9,
    back: Side.east,
  ),
  const Furniture(FurnitureKind.kiosk, Rect2(6.3, -7.4, 6.9, -6.4), 1.0),
  // Upstairs corridors
  const Furniture(
    FurnitureKind.lockers,
    Rect2(-16.4, 0.15, -10.6, 0.6),
    1.85,
    floor: 1,
  ),
  const Furniture(
    FurnitureKind.lockers,
    Rect2(11.6, 0.15, 17.4, 0.6),
    1.85,
    floor: 1,
  ),
  const Furniture(
    FurnitureKind.bench,
    Rect2(-23.6, 0.2, -20.4, 0.7),
    0.45,
    floor: 1,
  ),
  // Staff room
  const Furniture(
    FurnitureKind.table,
    Rect2(-20.4, -6, -17.8, -4.4),
    0.75,
    floor: 1,
  ),
  const Furniture(
    FurnitureKind.table,
    Rect2(-15.8, -4, -13.4, -2.6),
    0.75,
    floor: 1,
  ),
  const Furniture(
    FurnitureKind.shelf,
    Rect2(-23.4, -0.8, -20.2, -0.2),
    2.3,
    floor: 1,
  ),
  const Furniture(
    FurnitureKind.planter,
    Rect2(-13, -9.7, -12.4, -9.1),
    0.6,
    floor: 1,
  ),
  const Furniture(
    FurnitureKind.chair,
    Rect2(-19.8, -4.45, -19.35, -4),
    0.9,
    back: Side.south,
    floor: 1,
  ),
  const Furniture(
    FurnitureKind.chair,
    Rect2(-18.7, -6.4, -18.25, -5.95),
    0.9,
    floor: 1,
  ),
  const Furniture(
    FurnitureKind.chair,
    Rect2(-14.8, -2.65, -14.35, -2.2),
    0.9,
    back: Side.south,
    floor: 1,
  ),
  // Classroom 2-1
  for (final x in _rowsA)
    for (final z in _rowsZ) ...[
      Furniture(
        FurnitureKind.table,
        Rect2(x, z, x + 1.2, z + 0.6),
        0.72,
        floor: 1,
      ),
      Furniture(
        FurnitureKind.chair,
        Rect2(x + 0.38, z + 0.62, x + 0.83, z + 1.07),
        0.85,
        back: Side.south,
        floor: 1,
      ),
    ],
  // Broadcast room
  const Furniture(
    FurnitureKind.console,
    Rect2(-0.8, -9.2, 2, -8.3),
    0.8,
    floor: 1,
  ),
  const Furniture(
    FurnitureKind.serverRack,
    Rect2(-2.7, -9.7, -2, -8.7),
    2.1,
    floor: 1,
  ),
  const Furniture(
    FurnitureKind.chair,
    Rect2(1.4, -8.3, 1.85, -7.85),
    0.9,
    back: Side.south,
    floor: 1,
  ),
  const Furniture(FurnitureKind.table, Rect2(3.4, -5.4, 5, -4), 0.75, floor: 1),
  // Classroom 2-2
  for (final x in _rowsB)
    for (final z in _rowsZ) ...[
      Furniture(
        FurnitureKind.table,
        Rect2(x, z, x + 1.2, z + 0.6),
        0.72,
        floor: 1,
      ),
      Furniture(
        FurnitureKind.chair,
        Rect2(x + 0.38, z + 0.62, x + 0.83, z + 1.07),
        0.85,
        back: Side.south,
        floor: 1,
      ),
    ],
  // Server room
  const Furniture(
    FurnitureKind.driveRack,
    Rect2(17.6, -9.7, 20.4, -9.45),
    2,
    floor: 1,
  ),
  const Furniture(
    FurnitureKind.serverRack,
    Rect2(15, -7.6, 15.7, -6.6),
    2.1,
    floor: 1,
  ),
  const Furniture(
    FurnitureKind.serverRack,
    Rect2(15, -6.5, 15.7, -5.5),
    2.1,
    floor: 1,
  ),
  const Furniture(
    FurnitureKind.serverRack,
    Rect2(15, -5.4, 15.7, -4.4),
    2.1,
    floor: 1,
  ),
  const Furniture(
    FurnitureKind.serverRack,
    Rect2(22.6, -7.6, 23.3, -6.6),
    2.1,
    floor: 1,
  ),
  const Furniture(
    FurnitureKind.serverRack,
    Rect2(22.6, -6.5, 23.3, -5.5),
    2.1,
    floor: 1,
  ),
  const Furniture(
    FurnitureKind.serverRack,
    Rect2(22.6, -5.4, 23.3, -4.4),
    2.1,
    floor: 1,
  ),
  // Gym
  const Furniture(
    FurnitureKind.scannerDesk,
    Rect2(-26.6, 19.1, -25.8, 20.9),
    0.78,
  ),
  const Furniture(FurnitureKind.bench, Rect2(-35.6, 12, -35.1, 15), 0.45),
  const Furniture(FurnitureKind.bench, Rect2(-35.6, 25, -35.1, 28), 0.45),
  const Furniture(FurnitureKind.bench, Rect2(-17.2, 12, -16.7, 15), 0.45),
  // At the gates
  const Furniture(FurnitureKind.panelPost, Rect2(2.05, 29.5, 2.35, 29.7), 1.62),
  const Furniture(FurnitureKind.panelPost, Rect2(2.25, 73.3, 2.55, 73.5), 1.62),
  // Courtyard
  const Furniture(FurnitureKind.planter, Rect2(3.4, 16.4, 4.4, 17.4), 0.6),
  const Furniture(FurnitureKind.planter, Rect2(-4.4, 16.4, -3.4, 17.4), 0.6),
  const Furniture(FurnitureKind.bench, Rect2(6, 18, 6.5, 20.2), 0.45),
  const Furniture(FurnitureKind.bench, Rect2(-6.5, 18, -6, 20.2), 0.45),
  const Furniture(FurnitureKind.tree, Rect2(9.7, 17.7, 10.3, 18.3), 5.2),
  const Furniture(FurnitureKind.tree, Rect2(-10.3, 16.7, -9.7, 17.3), 5.8),
  const Furniture(FurnitureKind.tree, Rect2(11.2, 25.2, 11.8, 25.8), 5.6),
  const Furniture(FurnitureKind.tree, Rect2(-11.8, 26.2, -11.2, 26.8), 5),
];

/// What stands on the sports field: the stand, the goalposts and the poles of
/// the floodlights.
const List<Rect2> fieldSolids = [
  Rect2(32, 42, 35.4, 64),
  Rect2(-25.06, 50.14, -24.94, 50.26),
  Rect2(-25.06, 55.74, -24.94, 55.86),
  Rect2(24.94, 50.14, 25.06, 50.26),
  Rect2(24.94, 55.74, 25.06, 55.86),
  Rect2(-29.12, 35.88, -28.88, 36.12),
  Rect2(28.88, 35.88, 29.12, 36.12),
  Rect2(-29.12, 69.88, -28.88, 70.12),
  Rect2(28.88, 69.88, 29.12, 70.12),
];

/// Everything that always blocks the way on each floor. Doors come on top.
final List<List<Rect2>> solids = [
  for (final floor in const [0, 1])
    [
      ...walls[floor],
      ...stairRails,
      if (floor == 0) ...[...gymWalls, ...yardWalls, ...fences, ...fieldSolids],
      for (final item in furniture)
        if (item.floor == floor) item.bounds,
    ],
];

/// The evacuee starts at the locked front doors, facing into the building.
const double spawnX = 0;
const double spawnZ = 12;

/// Reaching this circle ends the game with an escape.
const double assemblyRadius = 1.6;
const double assemblyX = 0;

/// In the courtyard, and behind the main gate.
const double courtyardAssemblyZ = 24;
const double farAssemblyZ = 80;
