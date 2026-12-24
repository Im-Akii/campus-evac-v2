import 'dart:math' as math;

import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:test/test.dart';

import 'floor.dart';

void main() {
  final spots = spotsReachable(DoorId.values.toSet());
  Iterable<Spot> spotsFor(Device device) =>
      spots.where((spot) => canUse(device, spot.x, spot.z, floor: spot.floor));

  test('each one can be used, from its own room only', () {
    for (final device in devices) {
      final from = spotsFor(device);
      expect(from, isNotEmpty, reason: device.id);
      expect(
        {for (final spot in from) roomAt(spot.x, spot.z, spot.floor)},
        {device.room},
        reason: device.id,
      );
    }
  });

  test('no spot is within reach of two of the same incident', () {
    for (final device in devices) {
      for (final spot in spotsFor(device)) {
        final others = devicesFor(device.incident).where(
          (other) =>
              other != device &&
              canUse(other, spot.x, spot.z, floor: spot.floor),
        );
        expect(others, isEmpty, reason: '${device.id} at $spot');
      }
    }
  });

  test('the names are all different', () {
    expect({for (final d in devices) d.id}.length, devices.length);
    expect(deviceById('PC-03')!.room, RoomId.lab);
    expect(deviceById('PC-99'), isNull);
  });

  test('every room has a camera of its own, inside it', () {
    expect([for (final camera in securityCameras) camera.room], RoomId.values);
    for (final camera in securityCameras) {
      expect(roomAround(camera.x, camera.y, camera.z), camera.room);
    }
  });

  test('the camera in each room has every device in its picture', () {
    for (final device in devices) {
      final camera = cameraIn(device.room);
      double heading(double x, double z) =>
          math.atan2(x - camera.x, z - camera.z);
      var off =
          (heading(device.x, device.z) - heading(camera.lookX, camera.lookZ))
              .abs();
      if (off > math.pi) off = 2 * math.pi - off;
      expect(off, lessThan(40 * math.pi / 180), reason: device.id);
    }
  });
}
