import 'dart:math' as math;

import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';

import 'read_view.dart';

/// Somewhere to go, shown in the 3D view with a name and a distance.
typedef Waypoint = ({String label, double x, double y, double z});

/// Where the evacuee should go next, or null when the next thing to do is to
/// talk. That is so before the warden has chosen the stairs. In the computer lab that is always the case once they are inside:
/// which computer to look at is for the warden to say.
Waypoint? waypointFor(
  GameView view,
  Spot at, {
  required bool knowsRoutes,
}) {
  if (!view.isPlaying) return null;
  final target = view.headingRoom;
  final here = roomAt(at.x, at.z, at.floor) ?? RoomId.foyer;
  final changesFloor = roomById(target).floor != at.floor;
  final stairs = view.safeStairs;
  // Which stairs are safe is for the warden to say.
  if (changesFloor && stairs == null) return null;
  final door = doorTowards(
    here,
    target,
    usable: (door) =>
        view.level.uses(door) && isByStairs(door, stairs, from: here),
    x: at.x,
    z: at.z,
  );
  if (door != null) {
    return (
      label: changesFloor && !here.isStairs ? stairs!.label : target.label,
      x: door.x,
      y: door.bottom + 2.1,
      z: door.z,
    );
  }

  Waypoint device(DeviceKind kind) {
    final device = deviceOf(kind);
    return (
      label: device.id,
      x: device.x,
      y: roomById(device.room).bottom + device.y + 0.45,
      z: device.z,
    );
  }

  return switch ((view.step, view.missionRoom)) {
    (MissionStep.takeCard, _) => device(DeviceKind.accessCard),
    (MissionStep.evacuate, _) => (
      label: 'Assembly point',
      x: assemblyX,
      y: 1.5,
      z: view.level.assemblyZ,
    ),
    (MissionStep.investigate, RoomId.foyer) => device(DeviceKind.cardReader),
    (MissionStep.investigate, RoomId.library) => device(
      DeviceKind.mailTerminal,
    ),
    (MissionStep.investigate, RoomId.cafeteria) => device(
      knowsRoutes ? DeviceKind.badgeTerminal : DeviceKind.directory,
    ),
    (MissionStep.investigate, RoomId.yard) => device(DeviceKind.gateRelease),
    (MissionStep.investigate, RoomId.gym) => device(DeviceKind.wifiScanner),
    // Through the gate, until it locks again.
    (MissionStep.investigate, RoomId.field)
        when view.doors.contains(DoorId.fieldGate) =>
      (
        label: RoomId.field.label,
        x: doorById(DoorId.fieldGate).x,
        y: 2.1,
        z: doorById(DoorId.fieldGate).z,
      ),
    (MissionStep.investigate, RoomId.field) => device(DeviceKind.gatePanel),
    (MissionStep.investigate, RoomId.gate) => device(DeviceKind.gateTerminal),
    (MissionStep.investigate, RoomId.serverRoom) => device(
      DeviceKind.backupRack,
    ),
    (MissionStep.investigate, RoomId.staffRoom) => device(
      DeviceKind.dutyBoard,
    ),
    (MissionStep.investigate, RoomId.broadcast) => device(
      DeviceKind.broadcastConsole,
    ),
    _ => null,
  };
}

/// The device the evacuee is close to and looking at, if it has a use in the
/// room being worked on.
Device? deviceInFront(
  GameView view,
  double x,
  double z,
  double yaw, {
  int floor = 0,
}) {
  if (!view.isPlaying ||
      view.step == MissionStep.secured ||
      view.step == MissionStep.evacuate) {
    return null;
  }
  Device? best;
  var bestScore = double.infinity;
  for (final device in devicesFor(view.missionRoom)) {
    if (device.kind == DeviceKind.accessCard && view.cardTaken) continue;
    if (device.kind == DeviceKind.gatePanel &&
        view.doors.contains(DoorId.fieldGate)) {
      continue;
    }
    if (!canUse(device, x, z, floor: floor)) continue;
    final dx = device.x - x;
    final dz = device.z - z;
    final distance = math.sqrt(dx * dx + dz * dz);
    var off = (math.atan2(dx, -dz) - yaw) % (2 * math.pi);
    if (off > math.pi) off = 2 * math.pi - off;
    // Right next to something, there is no need to look straight at it.
    if (off > 0.95 && distance > 0.8) continue;
    final score = distance + off * 1.5;
    if (score < bestScore) {
      best = device;
      bestScore = score;
    }
  }
  return best;
}

/// What happens when the evacuee uses [device], and whether it does anything
/// at this point.
({String label, bool ready}) promptFor(
  GameView view,
  Device device,
) => !view.hasPower(device.room)
    ? (label: 'No power here. Ask your warden for light', ready: false)
    : switch (device.kind) {
        DeviceKind.accessCard => (
          label: 'Pick up the access card',
          ready: true,
        ),
        DeviceKind.cardReader => switch (view.step) {
          MissionStep.takeCard => (
            label: 'Needs the access card from the desk',
            ready: false,
          ),
          MissionStep.investigate => (
            label: 'Scan the access card',
            ready: true,
          ),
          _ => (label: 'Card scanned. Tell your warden', ready: false),
        },
        DeviceKind.mailTerminal => (
          label: 'Open the mail terminal',
          ready: true,
        ),
        DeviceKind.computer => (label: 'Inspect ${device.id}', ready: true),
        DeviceKind.directory => (label: 'Read the directory', ready: true),
        DeviceKind.badgeTerminal => (
          label: 'Open the badge terminal',
          ready: true,
        ),
        DeviceKind.backupRack => (
          label: 'Check the backup drives',
          ready: true,
        ),
        DeviceKind.dutyBoard => (label: 'Read the duty board', ready: true),
        DeviceKind.broadcastConsole => (
          label: 'Open the broadcast console',
          ready: true,
        ),
        DeviceKind.wifiScanner => (
          label: 'Open the Wi-Fi scanner',
          ready: true,
        ),
        DeviceKind.gatePanel =>
          view.step == MissionStep.investigate
              ? (
                  label: 'Read the code',
                  ready: view.evacuee?.gateCode != null,
                )
              : (label: 'Tell your warden the code', ready: false),
        DeviceKind.gateTerminal => (
          label: 'Open the gate terminal',
          ready: true,
        ),
        DeviceKind.gateRelease =>
          view.step == MissionStep.investigate
              ? (label: 'Request release of the front doors', ready: true)
              : (label: 'Requested. Tell your warden', ready: false),
      };
