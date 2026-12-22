import 'dart:math' as math;

import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:test/test.dart';

import 'floor.dart';

void main() {
  // Everything except the gate, which hides nothing the evacuee must use.
  final spots = spotsReachable(DoorId.values.toSet()..remove(DoorId.yardGate));

  test('each one can be used, from its own room only', () {
    for (final device in devices) {
      final from = spots.where((spot) => canUse(device, spot.$1, spot.$2));
      expect(from, isNotEmpty, reason: device.id);
      expect(from.map((spot) => roomAt(spot.$1, spot.$2)).toSet(), {
        device.room,
      }, reason: device.id);
    }
  });

  test('no spot is within reach of two', () {
    for (final (x, z) in spots) {
      expect(
        devices.where((device) => canUse(device, x, z)).length,
        lessThanOrEqualTo(1),
        reason: '$x, $z',
      );
    }
  });

  test('the names are all different', () {
    expect({for (final d in devices) d.id}.length, devices.length);
    expect(deviceById('PC-03')!.room, RoomId.lab);
    expect(deviceById('PC-99'), isNull);
  });

  test('the camera in each room has every device in its picture', () {
    for (final device in devices) {
      final camera = cameraIn(device.room);
      expect(roomAt(camera.x, camera.z), camera.room);
      double heading(double x, double z) =>
          math.atan2(x - camera.x, z - camera.z);
      final off =
          (heading(device.x, device.z) - heading(camera.lookX, camera.lookZ))
              .abs();
      expect(off, lessThan(40 * math.pi / 180), reason: device.id);
    }
  });
}
