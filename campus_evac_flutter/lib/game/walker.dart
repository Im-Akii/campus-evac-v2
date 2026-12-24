import 'dart:math' as math;

import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';

import 'game_connection.dart';
import 'read_view.dart';

/// Moves the evacuee on this screen and reports it to the server. It knows
/// nothing about how the campus is drawn, so a 2D view could use it as is.
class Walker {
  Walker(this._connection) {
    final view = _connection.view!;
    // The evacuee is always told where they are.
    x = view.evacueeX!;
    z = view.evacueeZ!;
    floor = view.evacueeFloor!;
    yaw = view.evacueeYaw!;
    _correctionId = view.correctionId;
  }

  final GameConnection _connection;

  late double x;
  late double z;

  /// 0 on the ground, 1 upstairs.
  late int floor;

  /// Zero faces north. Positive turns to the right.
  late double yaw;
  double pitch = 0;

  /// Metres walked, used for head movement and footsteps.
  double walked = 0;

  /// Input from -1 to 1. [forward] walks, [strafe] steps right, [turn] looks
  /// right.
  double forward = 0;
  double strafe = 0;
  double turn = 0;
  bool running = false;

  static const _sendEvery = 0.1;
  static const _turnSpeed = 2.2;

  late int _correctionId;
  double _sinceSent = 0;
  double _sentX = double.nan;
  double _sentZ = double.nan;
  double _sentYaw = double.nan;

  void look(double dx, double dy) {
    yaw += dx * 0.0042;
    pitch = (pitch - dy * 0.0034).clamp(-1.1, 1.1);
  }

  void step(double seconds) {
    final view = _connection.view!;
    if (view.correctionId != _correctionId) {
      _correctionId = view.correctionId;
      x = view.evacueeX!;
      z = view.evacueeZ!;
      floor = view.evacueeFloor!;
    }
    if (view.phase != GamePhase.playing || !_connection.online) return;

    // A long pause, such as a hidden tab, must not turn into one giant step.
    final dt = math.min(seconds, 0.1);
    yaw += turn * _turnSpeed * dt;
    final length = math.sqrt(forward * forward + strafe * strafe);
    if (length > 0) {
      final speed = running ? runSpeed : walkSpeed;
      final scale = speed * dt / math.max(1, length);
      final sin = math.sin(yaw);
      final cos = math.cos(yaw);
      final next = slideMove(
        x,
        z,
        (sin * forward + cos * strafe) * scale,
        (-cos * forward + sin * strafe) * scale,
        view.doors,
        floor: floor,
      );
      final dx = next.x - x;
      final dz = next.z - z;
      walked += math.sqrt(dx * dx + dz * dz);
      x = next.x;
      z = next.z;
      floor = next.floor;
    }

    _sinceSent += dt;
    if (_sinceSent >= _sendEvery) report();
  }

  /// Tells the server where the evacuee is, if that changed. Using a device
  /// calls this first, because the server checks the distance.
  void report() {
    if (x == _sentX && z == _sentZ && yaw == _sentYaw) return;
    _sinceSent = 0;
    _sentX = x;
    _sentZ = z;
    _sentYaw = yaw;
    _connection.send(
      PlayerInput(type: InputType.move, x: x, z: z, floor: floor, yaw: yaw),
    );
  }
}
