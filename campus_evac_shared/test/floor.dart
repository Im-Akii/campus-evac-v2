import 'package:campus_evac_shared/campus_evac_shared.dart';

const double gridStep = 0.25;

/// Flood-fills the campus on a grid, up the stairs too, and returns every spot
/// that can be reached.
List<Spot> spotsReachable(Set<DoorId> open) {
  final seen = <(int, int, int)>{(0, 0, 0)};
  final queue = <(int, int, int)>[(0, 0, 0)];
  final found = <Spot>[];
  while (queue.isNotEmpty) {
    final (i, j, floor) = queue.removeLast();
    final x = spawnX + i * gridStep;
    final z = spawnZ + j * gridStep;
    found.add((x: x, z: z, floor: floor));
    for (final (di, dj) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
      final nx = x + di * gridStep;
      final nz = z + dj * gridStep;
      // Look before walking: most neighbours were there already.
      final guess = (i + di, j + dj, floorAfter(nx, nz, floor));
      if (seen.contains(guess)) continue;
      final on = floorAlongPath(x, z, nx, nz, open, floor: floor);
      if (on == null) continue;
      if (seen.add((i + di, j + dj, on))) queue.add((i + di, j + dj, on));
    }
  }
  return found;
}

Set<RoomId> reachable(Set<DoorId> open) => {
  for (final spot in spotsReachable(open)) roomAt(spot.x, spot.z, spot.floor)!,
};
