import 'package:campus_evac_shared/campus_evac_shared.dart';

/// Flood-fills the floor on a grid and returns every spot that can be reached.
List<(double, double)> spotsReachable(Set<DoorId> open, {double step = 0.2}) {
  final seen = <(int, int)>{(0, 0)};
  final queue = <(int, int)>[(0, 0)];
  final found = <(double, double)>[];
  while (queue.isNotEmpty) {
    final (i, j) = queue.removeLast();
    final x = spawnX + i * step;
    final z = spawnZ + j * step;
    found.add((x, z));
    for (final next in [(i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)]) {
      if (seen.contains(next)) continue;
      final nx = spawnX + next.$1 * step;
      final nz = spawnZ + next.$2 * step;
      if (!isPathClear(x, z, nx, nz, open)) continue;
      seen.add(next);
      queue.add(next);
    }
  }
  return found;
}

Set<RoomId> reachable(Set<DoorId> open) => {
  for (final (x, z) in spotsReachable(open)) roomAt(x, z)!,
};
