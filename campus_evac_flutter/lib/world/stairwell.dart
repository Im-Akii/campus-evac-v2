import 'dart:math' as math;

import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter_scene/scene.dart';

import 'baked_mesh.dart';
import 'building.dart';

/// The steps, landings and parapets of both staircases.
void buildStairs(MeshBaker mesh) {
  const concrete = Rgba(0.62, 0.66, 0.61);
  const landing = Rgba(0.50, 0.62, 0.53);
  for (final side in const [-1.0, 1.0]) {
    Rect2 across(double inner, double outer, double from, double to) => Rect2(
      math.min(side * inner, side * outer),
      from,
      math.max(side * inner, side * outer),
      to,
    );
    // The floor at the foot, and the one at the top.
    mesh
      ..block(across(27, 30, stairFoot, 0), -0.2, 0.001, landing)
      ..block(across(24, 27, stairFoot, 0), 0, storeyHeight, landing)
      ..block(across(24, 30, -10, stairLanding), 0, storeyHeight / 2, landing);

    const steps = 11;
    const run = (stairFoot - stairLanding) / steps;
    const rise = storeyHeight / 2 / steps;
    for (var i = 0; i < steps; i++) {
      final z = stairFoot - i * run;
      final low = (i + 1) * rise;
      final high = storeyHeight - i * rise;
      for (final (inner, outer, top) in [
        (27.0, 30.0, low),
        (24.0, 27.0, high),
      ]) {
        mesh.block(across(inner, outer, z - run, z), 0, top, concrete);
      }
      // A strip on the edge of each step, on the side people come from.
      mesh
        ..block(
          across(27.1, 29.85, z - 0.07, z + 0.012),
          low - 0.045,
          low + 0.006,
          Finish.trim,
        )
        ..block(
          across(24.15, 26.9, z - run - 0.012, z - run + 0.07),
          high - 0.045,
          high + 0.006,
          Finish.trim,
        )
        // The parapet climbs with the inner flight.
        ..block(
          across(26.9, 27.1, z - run, z),
          0,
          high + 0.9,
          Finish.wall,
        )
        ..block(
          across(26.86, 27.14, z - run, z),
          high + 0.9,
          high + 0.97,
          Finish.trim,
        );
    }
    mesh
      ..block(
        across(26.9, 27.1, stairFoot, 0),
        0,
        storeyHeight + 0.9,
        Finish.wall,
      )
      ..block(
        across(26.86, 27.14, stairFoot, 0),
        storeyHeight + 0.9,
        storeyHeight + 0.97,
        Finish.trim,
      );
  }
}
