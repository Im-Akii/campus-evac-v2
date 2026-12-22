import 'dart:math' as math;

import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart' show SceneView;
import 'package:vector_math/vector_math.dart' as vm;

import '../game/game_connection.dart';
import '../game/guide.dart';
import '../game/read_view.dart';
import '../game/sound.dart';
import '../game/walker.dart';
import '../ui/guide_layer.dart';
import '../ui/material.dart';
import '../ui/theme.dart';
import '../world/campus_scene.dart';
import 'evacuee_hud.dart';
import 'terminal.dart';

/// First-person view for the player inside the building.
class EvacueeView extends StatefulWidget {
  const EvacueeView({
    super.key,
    required this.connection,
    required this.campus,
    required this.active,
    required this.controls,
  });

  final GameConnection connection;
  final CampusScene campus;

  /// False while the same person is looking at the other seat.
  final bool active;
  final Widget controls;

  @override
  State<EvacueeView> createState() => _EvacueeViewState();
}

class _EvacueeViewState extends State<EvacueeView> {
  late final Walker _walker = Walker(widget.connection);
  final ValueNotifier<GuideFrame?> _guide = ValueNotifier(null);

  /// What the evacuee can use from where they stand.
  Device? _near;

  /// The screen that is open, if any.
  Device? _open;
  bool _knowsRoutes = false;

  bool _touch = false;
  Offset _pad = Offset.zero;
  int _steps = 0;

  /// The controls this player has tried, for the tutorial.
  final Set<Control> _tried = {};

  /// Metres between footsteps.
  static const _stride = 1.3;

  GameView get _view => widget.connection.view!;
  CampusScene get _campus => widget.campus;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void didUpdateWidget(EvacueeView old) {
    super.didUpdateWidget(old);
    // The incident is over, so there is nothing left to do on its screens.
    final open = _open;
    if (open == null) return;
    final over = _view.step == MissionStep.secured;
    if (over || open.room != _view.missionRoom) _open = null;
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _guide.dispose();
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    if (!widget.active || event is! KeyDownEvent) return false;
    if (event.physicalKey == PhysicalKeyboardKey.keyE) {
      _use();
      return true;
    }
    final open = _open;
    if (open == null) return false;
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      _close();
      return true;
    }
    final number = const [
      PhysicalKeyboardKey.digit1,
      PhysicalKeyboardKey.digit2,
      PhysicalKeyboardKey.digit3,
      PhysicalKeyboardKey.digit4,
    ].indexOf(event.physicalKey);
    final targets = Terminal.targetsAt(open, _view.evacuee);
    if (number < 0 || number >= targets.length) return false;
    _choose(targets[number]);
    return true;
  }

  void _close() => setState(() => _open = null);

  void _choose(String target) {
    playCue(Cue.press);
    _walker.report();
    widget.connection.act(InputType.choose, target);
  }

  /// Uses whatever is in front of the evacuee, or steps away from a screen.
  void _use() {
    if (_open != null) return _close();
    final device = _near;
    if (device == null || !promptFor(_view, device).ready) return;
    _tried.add(Control.use);
    switch (device.kind) {
      case DeviceKind.accessCard:
        playCue(Cue.scan);
        _walker.report();
        widget.connection.act(InputType.takeCard);
      case DeviceKind.cardReader:
        playCue(Cue.scan);
        _walker.report();
        widget.connection.act(InputType.choose, _view.evacuee?.cardId);
      case DeviceKind.gateRelease:
        _choose('Emergency gate');
      case DeviceKind.directory:
        _knowsRoutes = true;
        _openScreen(device);
      case DeviceKind.mailTerminal ||
          DeviceKind.computer ||
          DeviceKind.badgeTerminal:
        _openScreen(device);
    }
  }

  void _openScreen(Device device) {
    playCue(Cue.press);
    _walker.report();
    setState(() => _open = device);
  }

  void _tick(Duration elapsed, double seconds) {
    _readKeys();
    final before = (_walker.x, _walker.z, _walker.yaw);
    _walker.step(seconds);
    if (_walker.x != before.$1 || _walker.z != before.$2) _try(Control.walk);
    if (_walker.yaw != before.$3) _try(Control.look);
    final steps = (_walker.walked / _stride).floor();
    if (steps != _steps) {
      _steps = steps;
      playCue(Cue.step);
    }

    final view = _view;
    final room = roomAt(_walker.x, _walker.z) ?? view.evacueeRoom;
    _campus.update(seconds, view, room: room, throughCamera: false);

    final near = deviceInFront(view, _walker.x, _walker.z, _walker.yaw);
    if (near != _near) setState(() => _near = near);
    _guide.value = GuideFrame(
      _campus.eyeCamera(
        x: _walker.x,
        z: _walker.z,
        yaw: _walker.yaw,
        pitch: _walker.pitch,
        walked: _walker.walked,
      ),
      _open != null ? const [] : _markers(view, room),
      aiming: near != null,
    );
  }

  void _readKeys() {
    // Physical keys, so WASD sits in the same place on every keyboard layout.
    final keys = HardwareKeyboard.instance.physicalKeysPressed;
    double axis(
      PhysicalKeyboardKey plus,
      PhysicalKeyboardKey minus, [
      PhysicalKeyboardKey? altPlus,
      PhysicalKeyboardKey? altMinus,
    ]) =>
        (keys.contains(plus) || keys.contains(altPlus) ? 1.0 : 0.0) -
        (keys.contains(minus) || keys.contains(altMinus) ? 1.0 : 0.0);

    // Nobody walks while they read a screen.
    final usable = widget.active && _open == null;
    _walker
      ..forward = usable
          ? axis(
                  PhysicalKeyboardKey.keyW,
                  PhysicalKeyboardKey.keyS,
                  PhysicalKeyboardKey.arrowUp,
                  PhysicalKeyboardKey.arrowDown,
                ) -
                _pad.dy
          : 0
      ..strafe = usable
          ? axis(PhysicalKeyboardKey.keyD, PhysicalKeyboardKey.keyA) + _pad.dx
          : 0
      ..turn = usable
          ? axis(PhysicalKeyboardKey.arrowRight, PhysicalKeyboardKey.arrowLeft)
          : 0;
  }

  void _try(Control control) {
    if (_view.missionRoom != RoomId.foyer || _tried.contains(control)) return;
    setState(() => _tried.add(control));
  }

  /// The warden's marks, and the way to go unless a mark is already there.
  List<GuideMarker> _markers(GameView view, RoomId room) {
    GuideMarker marker(
      String label,
      double x,
      double y,
      double z, {
      required bool mark,
    }) {
      final dx = x - _walker.x;
      final dz = z - _walker.z;
      return GuideMarker(
        label,
        vm.Vector3(x, y, z),
        math.sqrt(dx * dx + dz * dz),
        mark: mark,
      );
    }

    final way = waypointFor(view, room, knowsRoutes: _knowsRoutes);
    return [
      for (final id in view.marks)
        if (deviceById(id) case final device?)
          marker(id, device.x, device.y + 0.5, device.z, mark: true),
      if (way != null &&
          !view.marks.contains(way.label) &&
          _near?.id != way.label)
        marker(way.label, way.x, way.y, way.z, mark: false),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (widget.active) {
      _campus.showWalk(
        MediaQuery.sizeOf(context) * MediaQuery.devicePixelRatioOf(context),
      );
    }
    final view = _view;
    final near = _near;
    final open = _open;
    return ColoredBox(
      color: Sign.night,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) {
              final touch = event.kind == PointerDeviceKind.touch;
              if (touch != _touch) setState(() => _touch = touch);
            },
            onPointerMove: (event) =>
                _walker.look(event.delta.dx, event.delta.dy),
            child: SceneView(
              _campus.scene,
              onTick: _tick,
              warmUp: true,
              cameraBuilder: (_) => _campus.eyeCamera(
                x: _walker.x,
                z: _walker.z,
                yaw: _walker.yaw,
                pitch: _walker.pitch,
                walked: _walker.walked,
              ),
              loadingBuilder: (context, progress) => Center(
                child: Text('Loading the campus', style: strong(22)),
              ),
              errorBuilder: (context, error, retry) => Center(
                child: FilledButton(
                  onPressed: retry,
                  child: const Text('The 3D view did not load. Try again'),
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(painter: GuidePainter(_guide)),
            ),
          ),
          EvacueeHud(
            view: view,
            controls: widget.controls,
            tried: _tried,
            prompt: near == null || open != null ? null : promptFor(view, near),
            onUse: _use,
            movePad: _touch && open == null
                ? MovePad(onChanged: (value) => _pad = value)
                : null,
          ),
          if (open != null)
            Terminal(
              device: open,
              view: view,
              onChoose: _choose,
              onClose: _close,
            ),
        ],
      ),
    );
  }
}
