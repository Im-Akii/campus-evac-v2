import 'layout.dart';

/// The parts of the school that the warden can give power, one at a time, on
/// the levels with a blackout.
enum PowerZone {
  groundWest('Ground West'),
  groundEast('Ground East'),
  firstWest('First West'),
  firstEast('First East');

  const PowerZone(this.label);
  final String label;
}

/// Seconds between switching a zone on and the light coming back.
const double powerDelay = 3;

/// The zone a room is in. The halls and the stairs are in none, because they
/// always have weak emergency light. Neither are the grounds.
PowerZone? zoneOf(RoomId room) => switch (room) {
  RoomId.westCorridor || RoomId.library => PowerZone.groundWest,
  RoomId.eastCorridor || RoomId.lab || RoomId.cafeteria => PowerZone.groundEast,
  RoomId.upperWest ||
  RoomId.staffRoom ||
  RoomId.classroomA ||
  RoomId.broadcast => PowerZone.firstWest,
  RoomId.upperEast ||
  RoomId.serverRoom ||
  RoomId.classroomB => PowerZone.firstEast,
  _ => null,
};

/// The zone whose power holds a fire door open.
PowerZone? _zoneOfDoor(Door door) => zoneOf(door.to) ?? zoneOf(door.from);

/// Whether an unlocked [door] stands open by itself. Without power a fire door
/// falls shut, and people have to push it open. That holds the smoke back.
bool standsOpen(Door door, {required bool blackout, PowerZone? powered}) {
  if (!blackout) return true;
  return switch (door.kind) {
    DoorKind.fire => _zoneOfDoor(door) == powered,
    DoorKind.stairs => false,
    DoorKind.room || DoorKind.gate => true,
  };
}
