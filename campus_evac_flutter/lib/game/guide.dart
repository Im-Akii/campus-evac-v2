import 'dart:math' as math;

import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';

import 'read_view.dart';

/// Somewhere to go, shown in the 3D view with a name and a distance.
typedef Waypoint = ({String label, double x, double y, double z});

/// Where the evacuee should go next, or null when the next thing to do is to
/// talk. In the computer lab that is always the case once they are inside:
/// which computer to look at is for the warden to say.
Waypoint? waypointFor(
  GameView view,
  RoomId at, {
  required bool knowsRoutes,
}) {
  if (!view.isPlaying) return null;
  final mission = view.missionRoom;
  final target = view.step == MissionStep.secured && mission != RoomId.yard
      ? RoomId.values[mission.index + 1]
      : mission;
  final door = doorTowards(at, target);
  if (door != null) {
    return (label: target.label, x: door.x, y: 2.1, z: door.z);
  }

  Waypoint device(DeviceKind kind) {
    final device = deviceOf(kind);
    return (label: device.id, x: device.x, y: device.y + 0.45, z: device.z);
  }

  return switch ((view.step, mission)) {
    (MissionStep.takeCard, _) => device(DeviceKind.accessCard),
    (MissionStep.evacuate, _) => (
      label: 'Assembly point',
      x: assemblyX,
      y: 1.5,
      z: assemblyZ,
    ),
    (MissionStep.investigate, RoomId.foyer) => device(DeviceKind.cardReader),
    (MissionStep.investigate, RoomId.library) => device(
      DeviceKind.mailTerminal,
    ),
    (MissionStep.investigate, RoomId.cafeteria) => device(
      knowsRoutes ? DeviceKind.badgeTerminal : DeviceKind.directory,
    ),
    (MissionStep.investigate, RoomId.yard) => device(DeviceKind.gateRelease),
    _ => null,
  };
}

/// The device the evacuee is close to and looking at, if it has a use in the
/// room being worked on.
Device? deviceInFront(GameView view, double x, double z, double yaw) {
  if (!view.isPlaying ||
      view.step == MissionStep.secured ||
      view.step == MissionStep.evacuate) {
    return null;
  }
  Device? best;
  var bestScore = double.infinity;
  for (final device in devicesIn(view.missionRoom)) {
    if (device.kind == DeviceKind.accessCard && view.cardTaken) continue;
    if (!canUse(device, x, z)) continue;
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
({String label, bool ready}) promptFor(GameView view, Device device) =>
    switch (device.kind) {
      DeviceKind.accessCard => (label: 'Pick up the access card', ready: true),
      DeviceKind.cardReader => switch (view.step) {
        MissionStep.takeCard => (
          label: 'Needs the access card from the desk',
          ready: false,
        ),
        MissionStep.investigate => (label: 'Scan the access card', ready: true),
        _ => (label: 'Card scanned. Tell your warden', ready: false),
      },
      DeviceKind.mailTerminal => (label: 'Open the mail terminal', ready: true),
      DeviceKind.computer => (label: 'Inspect ${device.id}', ready: true),
      DeviceKind.directory => (label: 'Read the directory', ready: true),
      DeviceKind.badgeTerminal => (
        label: 'Open the badge terminal',
        ready: true,
      ),
      DeviceKind.gateRelease =>
        view.step == MissionStep.investigate
            ? (label: 'Request the emergency gate', ready: true)
            : (label: 'Requested. Tell your warden', ready: false),
    };
