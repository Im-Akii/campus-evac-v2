import 'layout.dart';

enum DeviceKind {
  accessCard,
  cardReader,
  mailTerminal,
  computer,

  /// Who is in which room, on the wall of the cafeteria.
  peopleBoard,

  /// Resets the password of an account.
  accountTerminal,
  gateRelease,

  /// The backup drives in the server room.
  backupRack,

  /// Who has which job, in the staff room.
  dutyBoard,

  /// The phone lines in the broadcast room.
  callConsole,
  wifiScanner,

  /// On the gate to the sports field, where the hacker locks it again.
  gatePanel,

  /// At the main gate, where the team locks the stolen account.
  gateTerminal,
}

/// Something in the campus that the evacuee can use and the warden can mark.
class Device {
  const Device(
    this.id,
    this.kind,
    this.room,
    this.x,
    this.y,
    this.z, {
    RoomId? incident,
  }) : incident = incident ?? room;

  /// Also the name on both screens, so the players can say it to each other.
  final String id;
  final DeviceKind kind;
  final RoomId room;

  /// The incident it belongs to, named after the place where that happens. For
  /// nearly all of them that is the room they are in.
  final RoomId incident;
  final double x;

  /// How high up it is above the floor, which is where its marker points.
  final double y;
  final double z;

  /// How close the evacuee must be to use it. Big boards can be read from
  /// further away.
  double get reach =>
      kind == DeviceKind.peopleBoard || kind == DeviceKind.dutyBoard
      ? deviceReach + 0.7
      : deviceReach;

  double distanceSquared(double x, double z) {
    final dx = x - this.x;
    final dz = z - this.z;
    return dx * dx + dz * dz;
  }

  bool isWithin(double distance, double x, double z) =>
      distanceSquared(x, z) <= distance * distance;
}

/// How close the evacuee must be to use most devices.
const double deviceReach = 2.2;

/// The server allows a little more, because the last position it heard is up to
/// a tenth of a second old.
const double deviceReachLimit = deviceReach + 0.6;

/// Clues are sent from further away still, so that a screen is never blank
/// when it is opened, even on a slow connection.
const double clueReach = deviceReach + 2;

const List<Device> devices = [
  Device('Access card', DeviceKind.accessCard, RoomId.foyer, -2, 1.2, 9),
  Device('Door reader', DeviceKind.cardReader, RoomId.foyer, -5.75, 1.3, 3.7),
  Device(
    'Front door release',
    DeviceKind.gateRelease,
    RoomId.foyer,
    2,
    1.35,
    13.8,
    incident: RoomId.yard,
  ),
  Device(
    'Mail terminal',
    DeviceKind.mailTerminal,
    RoomId.library,
    -13.8,
    1.3,
    -9.35,
  ),
  // Left to right as seen from the door, nearest first.
  Device('PC-01', DeviceKind.computer, RoomId.lab, -5, 1.15, -3.5),
  Device('PC-02', DeviceKind.computer, RoomId.lab, 3, 1.15, -3.5),
  Device('PC-03', DeviceKind.computer, RoomId.lab, -5, 1.15, -8.2),
  Device('PC-04', DeviceKind.computer, RoomId.lab, 3, 1.15, -8.2),
  Device(
    'People board',
    DeviceKind.peopleBoard,
    RoomId.cafeteria,
    14,
    1.6,
    -9.8,
  ),
  Device(
    'Account terminal',
    DeviceKind.accountTerminal,
    RoomId.cafeteria,
    6.6,
    1.4,
    -6.9,
  ),
  Device(
    'Backup drives',
    DeviceKind.backupRack,
    RoomId.serverRoom,
    19,
    1.35,
    -9.4,
  ),
  Device('Duty board', DeviceKind.dutyBoard, RoomId.staffRoom, -18, 1.6, -9.8),
  Device(
    'Call console',
    DeviceKind.callConsole,
    RoomId.broadcast,
    0.6,
    1.15,
    -8.7,
  ),
  Device('Wi-Fi scanner', DeviceKind.wifiScanner, RoomId.gym, -26, 1.15, 20),
  Device(
    'Gate lock',
    DeviceKind.gatePanel,
    RoomId.yard,
    2.2,
    1.35,
    29.45,
    incident: RoomId.field,
  ),
  Device(
    'Gate terminal',
    DeviceKind.gateTerminal,
    RoomId.field,
    2.4,
    1.35,
    73.25,
    incident: RoomId.gate,
  ),
];

/// Whether somebody standing here can use [device], or is within [reach] of it.
/// Being near it on the other side of a wall does not count.
bool canUse(
  Device device,
  double x,
  double z, {
  int floor = 0,
  double? reach,
}) =>
    roomAt(x, z, floor) == device.room &&
    device.isWithin(reach ?? device.reach, x, z);

Device? deviceById(String id) =>
    devices.where((device) => device.id == id).firstOrNull;

Device deviceOf(DeviceKind kind) =>
    devices.firstWhere((device) => device.kind == kind);

/// The devices of one incident.
Iterable<Device> devicesFor(RoomId incident) =>
    devices.where((device) => device.incident == incident);

/// A fixed camera the warden can watch one room through.
class SecurityCamera {
  const SecurityCamera(
    this.room, {
    required this.x,
    required this.y,
    required this.z,
    required this.lookX,
    required this.lookY,
    required this.lookZ,
  });

  final RoomId room;
  final double x;
  final double y;
  final double z;

  /// The spot on the floor plan the camera points at.
  final double lookX;
  final double lookY;
  final double lookZ;

  int get number => room.index + 1;
}

const List<SecurityCamera> securityCameras = [
  SecurityCamera(
    RoomId.foyer,
    x: 5.5,
    y: 3.1,
    z: 0.6,
    lookX: -1.6,
    lookY: 0.7,
    lookZ: 9,
  ),
  SecurityCamera(
    RoomId.library,
    x: -8.6,
    y: 3.1,
    z: -0.7,
    lookX: -15.5,
    lookY: 0.6,
    lookZ: -6,
  ),
  SecurityCamera(
    RoomId.lab,
    x: 5.4,
    y: 3.1,
    z: -0.6,
    lookX: -2.5,
    lookY: 0.4,
    lookZ: -6.4,
  ),
  SecurityCamera(
    RoomId.cafeteria,
    x: 21.4,
    y: 3.1,
    z: -0.6,
    lookX: 12.6,
    lookY: 0.6,
    lookZ: -6.6,
  ),
  SecurityCamera(
    RoomId.yard,
    x: 5.6,
    y: 4.4,
    z: 14.5,
    lookX: -1,
    lookY: 0.4,
    lookZ: 24,
  ),
  SecurityCamera(
    RoomId.westCorridor,
    x: -6.6,
    y: 3.1,
    z: 3.5,
    lookX: -17,
    lookY: 0.7,
    lookZ: 1.8,
  ),
  SecurityCamera(
    RoomId.eastCorridor,
    x: 6.6,
    y: 3.1,
    z: 3.5,
    lookX: 17,
    lookY: 0.7,
    lookZ: 1.8,
  ),
  SecurityCamera(
    RoomId.westStairs,
    x: -24.5,
    y: 6.8,
    z: -0.6,
    lookX: -28,
    lookY: 1.8,
    lookZ: -7,
  ),
  SecurityCamera(
    RoomId.eastStairs,
    x: 24.5,
    y: 6.8,
    z: -0.6,
    lookX: 28,
    lookY: 1.8,
    lookZ: -7,
  ),
  SecurityCamera(
    RoomId.upperHall,
    x: 5.5,
    y: 6.9,
    z: 3.5,
    lookX: -2,
    lookY: 4.5,
    lookZ: 1.4,
  ),
  SecurityCamera(
    RoomId.upperWest,
    x: -6.6,
    y: 6.9,
    z: 3.5,
    lookX: -17,
    lookY: 4.5,
    lookZ: 1.8,
  ),
  SecurityCamera(
    RoomId.upperEast,
    x: 6.6,
    y: 6.9,
    z: 3.5,
    lookX: 17,
    lookY: 4.5,
    lookZ: 1.8,
  ),
  SecurityCamera(
    RoomId.staffRoom,
    x: -12.6,
    y: 6.9,
    z: -0.6,
    lookX: -18.6,
    lookY: 4.4,
    lookZ: -6,
  ),
  SecurityCamera(
    RoomId.classroomA,
    x: -3.6,
    y: 6.9,
    z: -0.6,
    lookX: -8,
    lookY: 4.4,
    lookZ: -5.4,
  ),
  SecurityCamera(
    RoomId.broadcast,
    x: 5.4,
    y: 6.9,
    z: -0.6,
    lookX: 1,
    lookY: 4.4,
    lookZ: -5.4,
  ),
  SecurityCamera(
    RoomId.classroomB,
    x: 13.4,
    y: 6.9,
    z: -0.6,
    lookX: 9.6,
    lookY: 4.4,
    lookZ: -5.4,
  ),
  SecurityCamera(
    RoomId.serverRoom,
    x: 23.4,
    y: 6.9,
    z: -0.6,
    lookX: 18,
    lookY: 4.4,
    lookZ: -5.6,
  ),
  SecurityCamera(
    RoomId.gym,
    x: -16.6,
    y: 5,
    z: 10.8,
    lookX: -26,
    lookY: 0.6,
    lookZ: 21,
  ),
  SecurityCamera(
    RoomId.field,
    x: 12,
    y: 6,
    z: 44,
    lookX: 0,
    lookY: 0,
    lookZ: 66,
  ),
  SecurityCamera(
    RoomId.gate,
    x: 7.4,
    y: 4,
    z: 74.6,
    lookX: 0,
    lookY: 0.6,
    lookZ: 80,
  ),
];

/// Every room has one, in the order of [RoomId].
SecurityCamera cameraIn(RoomId room) => securityCameras[room.index];
