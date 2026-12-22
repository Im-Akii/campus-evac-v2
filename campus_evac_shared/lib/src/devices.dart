import 'layout.dart';

enum DeviceKind {
  accessCard,
  cardReader,
  mailTerminal,
  computer,
  directory,
  badgeTerminal,
  gateRelease,
}

/// Something in the campus that the evacuee can use and the warden can mark.
class Device {
  const Device(this.id, this.kind, this.room, this.x, this.y, this.z);

  /// Also the name on both screens, so the players can say it to each other.
  final String id;
  final DeviceKind kind;
  final RoomId room;
  final double x;

  /// How high up it is, which is where its marker points.
  final double y;
  final double z;

  /// How close the evacuee must be to use it. The directory is a big board,
  /// which people read from further away.
  double get reach =>
      kind == DeviceKind.directory ? deviceReach + 0.9 : deviceReach;

  double distanceSquared(double x, double z) {
    final dx = x - this.x;
    final dz = z - this.z;
    return dx * dx + dz * dz;
  }

  bool isWithin(double distance, double x, double z) =>
      distanceSquared(x, z) <= distance * distance;
}

/// How close the evacuee must be to use most devices.
const double deviceReach = 1.9;

/// The server allows a little more, because the last position it heard is up to
/// a tenth of a second old.
const double deviceReachLimit = deviceReach + 0.6;

/// Clues are sent from further away still, so that a screen is never blank
/// when it is opened, even on a slow connection.
const double clueReach = deviceReach + 2;

const List<Device> devices = [
  Device('Access card', DeviceKind.accessCard, RoomId.foyer, -2, 1.2, 9),
  Device('Door reader', DeviceKind.cardReader, RoomId.foyer, 1.5, 1.3, 6.25),
  Device(
    'Mail terminal',
    DeviceKind.mailTerminal,
    RoomId.library,
    2.2,
    1.3,
    -5.35,
  ),
  // Left to right as seen from the door, nearest first.
  Device('PC-01', DeviceKind.computer, RoomId.lab, 11.7, 1.15, -3),
  Device('PC-02', DeviceKind.computer, RoomId.lab, 11.7, 1.15, 3),
  Device('PC-03', DeviceKind.computer, RoomId.lab, 16.7, 1.15, -3),
  Device('PC-04', DeviceKind.computer, RoomId.lab, 16.7, 1.15, 3),
  Device(
    'Campus directory',
    DeviceKind.directory,
    RoomId.cafeteria,
    12,
    1.6,
    -17.8,
  ),
  Device(
    'Badge terminal',
    DeviceKind.badgeTerminal,
    RoomId.cafeteria,
    7.6,
    1.4,
    -14.9,
  ),
  Device('Gate release', DeviceKind.gateRelease, RoomId.yard, 0.5, 1.3, -10.4),
];

/// Whether somebody standing here can use [device], or is within [reach] of it.
/// Being near it on the other side of a wall does not count.
bool canUse(Device device, double x, double z, {double? reach}) =>
    roomAt(x, z) == device.room && device.isWithin(reach ?? device.reach, x, z);

Device? deviceById(String id) =>
    devices.where((device) => device.id == id).firstOrNull;

Device deviceOf(DeviceKind kind) =>
    devices.firstWhere((device) => device.kind == kind);

Iterable<Device> devicesIn(RoomId room) =>
    devices.where((device) => device.room == room);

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
    x: 3.6,
    y: 3,
    z: 13.4,
    lookX: -0.7,
    lookY: 0.7,
    lookZ: 7.6,
  ),
  SecurityCamera(
    RoomId.library,
    x: 6.6,
    y: 3.1,
    z: 4.7,
    lookX: -0.4,
    lookY: 0.6,
    lookZ: -2.6,
  ),
  SecurityCamera(
    RoomId.lab,
    x: 7.5,
    y: 3.1,
    z: 5.5,
    lookX: 14,
    lookY: 0.7,
    lookZ: -0.7,
  ),
  SecurityCamera(
    RoomId.cafeteria,
    x: 18.5,
    y: 3.1,
    z: -6.6,
    lookX: 11.4,
    lookY: 0.7,
    lookZ: -13.6,
  ),
  SecurityCamera(
    RoomId.yard,
    x: 6.5,
    y: 3.2,
    z: -6.7,
    lookX: -1.4,
    lookY: 0.7,
    lookZ: -12.4,
  ),
];

SecurityCamera cameraIn(RoomId room) => securityCameras[room.index];
