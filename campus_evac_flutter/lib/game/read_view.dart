import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';

/// The game state in the terms of the shared rules, instead of plain names.
extension ReadView on GameView {
  Set<DoorId> get doors => {
    for (final name in openDoors) DoorId.values.byName(name),
  };

  /// The incident the team is working on, named after its place.
  RoomId get missionRoom => RoomId.values.byName(mission);

  /// The room the evacuee has to get to.
  RoomId get headingRoom => RoomId.values.byName(heading);

  /// The room the evacuee is in, or null while the warden cannot see them.
  RoomId? get evacueeRoom {
    final (x, z, floor) = (evacueeX, evacueeZ, evacueeFloor);
    if (x == null || z == null || floor == null) return null;
    return roomAt(x, z, floor) ?? RoomId.foyer;
  }

  Level get level => Level.values.byName(levelName);

  /// The zone the warden switched on, even if it takes a moment longer.
  PowerZone? get zone => PowerZone.values.asNameMap()[poweredZone];

  /// Whether the lights and terminals in [room] work.
  bool hasPower(RoomId room) {
    final needed = zoneOf(room);
    return !level.hasBlackout ||
        needed == null ||
        (needed == zone && powerIn == null);
  }

  /// Whether an unlocked door stands open, or has to be pushed.
  bool holdsOpen(Door door) => standsOpen(
    door,
    blackout: level.hasBlackout,
    powered: powerIn == null ? zone : null,
  );

  double smokeAt(RoomId room) => smokeByRoom[room.name] ?? 0;

  bool get isPlaying => phase == GamePhase.playing;
}
