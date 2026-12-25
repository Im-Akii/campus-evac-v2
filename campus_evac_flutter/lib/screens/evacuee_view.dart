import 'dart:math' as math;

import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart' show PerspectiveCamera, SceneView;
import 'package:vector_math/vector_math.dart' as vm;

import '../game/browser.dart';
import '../game/game_connection.dart';
import '../game/guide.dart';
import '../game/read_view.dart';
import '../game/sound.dart';
import '../game/talk.dart';
import '../game/walker.dart';
import '../ui/guide_layer.dart';
import '../ui/material.dart';
import '../ui/theme.dart';
import '../ui/torch.dart';
import '../ui/touch.dart';
import '../world/campus_scene.dart';
import '../world/fixtures.dart' show faceOf;
import 'evacuee_hud.dart';
import 'terminal.dart';

/// First-person view for the player inside the building.
class EvacueeView extends StatefulWidget {
  const EvacueeView({
    super.key,
    required this.connection,
    required this.campus,
    required this.active,
    required this.talk,
    required this.onHint,
    required this.onSwitch,
  });

  final GameConnection connection;
  final CampusScene campus;

  /// False while the same person is looking at the other seat.
  final bool active;

  /// Null for somebody playing alone.
  final Talk? talk;
  final VoidCallback onHint;

  /// Null when somebody else holds the other seat.
  final VoidCallback? onSwitch;

  @override
  State<EvacueeView> createState() => _EvacueeViewState();
}

class _EvacueeViewState extends State<EvacueeView> {
  late final Walker _walker = Walker(widget.connection);
  final ValueNotifier<GuideFrame?> _guide = ValueNotifier(null);
  final ValueNotifier<double> _promptHeight = ValueNotifier(0.7);
  final ValueNotifier<double> _darkness = ValueNotifier(0);

  /// What the evacuee can use from where they stand.
  Device? _near;

  /// The screen that is open, if any.
  Device? _open;
  bool _knowsRoutes = false;

  /// Keys that were down when the window lost the keyboard. It is never told
  /// when they go up, and nobody should keep walking because of that.
  final Set<PhysicalKeyboardKey> _stuckKeys = {};
  late final AppLifecycleListener _lifecycle;

  Offset _pad = Offset.zero;

  /// Holds the mouse after a click on the view, so that moving it looks around.
  late final HeldMouse _mouse;

  /// Whether to take the mouse again after a screen or the messages needed it.
  bool _wantsMouse = false;
  bool _couldWalk = false;

  /// Where a press on the view began, to tell a click from a drag.
  Offset? _pressedAt;

  /// A held mouse moves further than a drag does.
  static const _mouseSpeed = 0.55;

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
    final keyboard = HardwareKeyboard.instance..addHandler(_onKey);
    _lifecycle = AppLifecycleListener(
      onInactive: () => _stuckKeys.addAll(keyboard.physicalKeysPressed),
    );
    _mouse = HeldMouse(
      onMove: (dx, dy) {
        if (!_canWalk) return;
        _walker.look(dx * _mouseSpeed, dy * _mouseSpeed);
        _try(Control.look);
      },
      onPress: () {
        if (_canWalk) _use();
      },
      // It can arrive late, when a screen is open already.
      onTaken: () {
        if (!_canWalk) _mouse.release();
      },
      onLost: () => _wantsMouse = false,
    );
    widget.talk?.addListener(_shareMouse);
  }

  @override
  void didUpdateWidget(EvacueeView old) {
    super.didUpdateWidget(old);
    // The incident is over, so there is nothing left to do on its screens.
    final open = _open;
    final over =
        _view.step == MissionStep.secured ||
        // A screen goes black with the lights.
        open != null && !_view.hasPower(open.room);
    if (over ||
        _view.step == MissionStep.evacuate ||
        _open?.incident != _view.missionRoom) {
      _open = null;
    }
    _shareMouse();
  }

  /// Nobody walks or looks around while they read a screen or write.
  bool get _canWalk =>
      widget.active &&
      _open == null &&
      _view.isPlaying &&
      !(widget.talk?.isOpen ?? false);

  /// Gives the mouse back while there is something to click on, and takes it
  /// again afterwards. Only a change counts: this runs with every view.
  void _shareMouse() {
    final canWalk = _canWalk;
    if (canWalk == _couldWalk) return;
    _couldWalk = canWalk;
    if (!canWalk) {
      _mouse.release();
    } else if (_wantsMouse) {
      _mouse.take();
    }
  }

  void _onPressEnd(PointerUpEvent event) {
    final from = _pressedAt;
    _pressedAt = null;
    if (from == null || event.kind != PointerDeviceKind.mouse) return;
    if ((event.position - from).distance > 5 || !_canWalk) return;
    _wantsMouse = true;
    _mouse.take();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _lifecycle.dispose();
    widget.talk?.removeListener(_shareMouse);
    _mouse.dispose();
    _guide.dispose();
    _promptHeight.dispose();
    _darkness.dispose();
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    _stuckKeys.remove(event.physicalKey);
    if (!widget.active || event is! KeyDownEvent || isTyping) return false;
    if (event.physicalKey == PhysicalKeyboardKey.keyE) {
      _use();
      return true;
    }
    final open = _open;
    if (open == null) return false;
    if (event.logicalKey == LogicalKeyboardKey.escape &&
        !(widget.talk?.isOpen ?? false)) {
      _close();
      return true;
    }
    final number = placeOf(event);
    final targets = Terminal.targetsAt(open, _view.evacuee);
    if (number == null || number >= targets.length) return false;
    _choose(targets[number]);
    return true;
  }

  void _close() {
    setState(() => _open = null);
    _shareMouse();
  }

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
        _choose('Front doors');
      case DeviceKind.gatePanel:
        playCue(Cue.scan);
        _walker.report();
        widget.connection.act(InputType.choose, _view.evacuee?.gateCode);
      case DeviceKind.directory:
        _knowsRoutes = true;
        _openScreen(device);
      case DeviceKind.mailTerminal ||
          DeviceKind.computer ||
          DeviceKind.badgeTerminal ||
          DeviceKind.backupRack ||
          DeviceKind.dutyBoard ||
          DeviceKind.broadcastConsole ||
          DeviceKind.wifiScanner ||
          DeviceKind.gateTerminal:
        _openScreen(device);
    }
  }

  void _openScreen(Device device) {
    playCue(Cue.press);
    _walker.report();
    setState(() => _open = device);
    _shareMouse();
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
    final room =
        roomAt(_walker.x, _walker.z, _walker.floor) ?? view.evacueeRoom;
    _campus.update(seconds, view, room: room, throughCamera: false);
    _darkness.value = (_campus.darkness * 50).round() / 50;

    final near = deviceInFront(
      view,
      _walker.x,
      _walker.z,
      _walker.yaw,
      floor: _walker.floor,
    );
    if (near != _near) setState(() => _near = near);
    final eye = _eye();
    if (near != null) {
      _promptHeight.value = _heightFor(near, eye, MediaQuery.sizeOf(context));
    }
    _guide.value = GuideFrame(
      eye,
      _open != null ? const [] : _markers(view),
      aiming: near != null,
    );
  }

  PerspectiveCamera _eye() => _campus.eyeCamera(
    x: _walker.x,
    z: _walker.z,
    floor: _walker.floor,
    yaw: _walker.yaw,
    pitch: _walker.pitch,
    walked: _walker.walked,
  );

  /// How far down the view the prompt for [device] goes: below it, or above it
  /// when there is no space left. Either way it is clear of the crosshair.
  static double _heightFor(Device device, PerspectiveCamera eye, Size size) {
    final face = faceOf(device);
    double heightOf(double side) {
      final edge = face.center + vm.Vector3(0, side * face.height / 2, 0);
      return (1 - seenBy(eye, edge).up) / 2;
    }

    const gap = 0.07;
    final lowest = 1 - (EvacueeHud.edges(size).bottom + 32) / size.height;
    final below = math.max(heightOf(-1) + gap, 0.62);
    if (below < math.min(lowest, 0.85)) return below;
    return (heightOf(1) - gap).clamp(0.2, 0.42);
  }

  void _readKeys() {
    // Physical keys, so WASD sits in the same place on every keyboard layout.
    final keys = HardwareKeyboard.instance.physicalKeysPressed.difference(
      _stuckKeys,
    );
    double axis(
      PhysicalKeyboardKey plus,
      PhysicalKeyboardKey minus, [
      PhysicalKeyboardKey? altPlus,
      PhysicalKeyboardKey? altMinus,
    ]) =>
        (keys.contains(plus) || keys.contains(altPlus) ? 1.0 : 0.0) -
        (keys.contains(minus) || keys.contains(altMinus) ? 1.0 : 0.0);

    // On a phone the pad still works beside the messages.
    final usable = widget.active && _open == null;
    final typing = isTyping;
    double keyed(double amount) => usable && !typing ? amount : 0;
    final pad = usable ? _pad : Offset.zero;
    _walker
      // On the pad, all the way to the edge.
      ..running =
          keys.contains(PhysicalKeyboardKey.shiftLeft) ||
          keys.contains(PhysicalKeyboardKey.shiftRight) ||
          pad.distance > 0.99
      ..forward =
          keyed(
            axis(
              PhysicalKeyboardKey.keyW,
              PhysicalKeyboardKey.keyS,
              PhysicalKeyboardKey.arrowUp,
              PhysicalKeyboardKey.arrowDown,
            ),
          ) -
          pad.dy
      ..strafe =
          keyed(axis(PhysicalKeyboardKey.keyD, PhysicalKeyboardKey.keyA)) +
          pad.dx
      ..turn = keyed(
        axis(PhysicalKeyboardKey.arrowRight, PhysicalKeyboardKey.arrowLeft),
      );
  }

  void _try(Control control) {
    if (_view.missionRoom != RoomId.foyer || _tried.contains(control)) return;
    setState(() => _tried.add(control));
  }

  /// The warden's marks, and the way to go unless a mark is already there.
  List<GuideMarker> _markers(GameView view) {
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

    final way = waypointFor(view, (
      x: _walker.x,
      z: _walker.z,
      floor: _walker.floor,
    ), knowsRoutes: _knowsRoutes);
    return [
      for (final id in view.marks)
        if (deviceById(id) case final device?)
          marker(
            id,
            device.x,
            roomById(device.room).bottom + device.y + 0.5,
            device.z,
            mark: true,
          ),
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
            onPointerDown: (event) => _pressedAt = event.position,
            onPointerUp: _onPressEnd,
            onPointerMove: (event) {
              // A small screen has less space to drag over.
              final drag = event.delta * (usesTouch.value ? 1.5 : 1);
              _walker.look(drag.dx, drag.dy);
              _try(Control.look);
            },
            // The 3D view is painted with every frame, the rest only when it
            // changes, so they do not share a layer.
            child: RepaintBoundary(
              child: SceneView(
                _campus.scene,
                pixelRatio: MediaQuery.devicePixelRatioOf(context),
                onTick: _tick,
                warmUp: true,
                cameraBuilder: (_) => _eye(),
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
          ),
          IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(painter: TorchPainter(_darkness)),
            ),
          ),
          IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: GuidePainter(
                  _guide,
                  edges: EvacueeHud.edges(MediaQuery.sizeOf(context)),
                ),
              ),
            ),
          ),
          if (usesTouch.value && open == null)
            WalkZone(onChanged: (value) => _pad = value),
          EvacueeHud(
            view: view,
            tried: _tried,
            talk: widget.talk,
            onHint: widget.onHint,
            onSwitch: widget.onSwitch,
            prompt: near == null || open != null ? null : promptFor(view, near),
            promptHeight: _promptHeight,
            onUse: _use,
            movePad: usesTouch.value && open == null
                ? MovePad(onChanged: (value) => _pad = value)
                : null,
          ),
          if (open != null)
            BlockSemantics(
              child: Terminal(
                device: open,
                view: view,
                onChoose: _choose,
                onClose: _close,
                talk: widget.talk,
                onSwitch: widget.onSwitch,
              ),
            ),
        ],
      ),
    );
  }
}
