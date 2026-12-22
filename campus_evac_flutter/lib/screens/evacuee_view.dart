import 'dart:async';
import 'dart:math' as math;

import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart' show SceneView;

import '../game/game_connection.dart';
import '../game/sound.dart';
import '../game/walker.dart';
import '../ui/material.dart';
import '../ui/message_bar.dart';
import '../ui/theme.dart';
import '../world/campus_scene.dart';
import 'puzzle_panel.dart';

/// First-person view for the player inside the building.
class EvacueeView extends StatefulWidget {
  const EvacueeView({
    super.key,
    required this.connection,
    required this.campus,
    required this.active,
  });

  final GameConnection connection;
  final CampusScene campus;

  /// False while the same person is looking at the other seat.
  final bool active;

  @override
  State<EvacueeView> createState() => _EvacueeViewState();
}

class _EvacueeViewState extends State<EvacueeView> {
  late final Walker _walker = Walker(widget.connection);
  bool _panelOpen = false;
  bool _touch = false;
  Offset _pad = Offset.zero;
  int _shownMessage = -1;
  int _steps = 0;
  Timer? _messageTimer;

  /// Metres between footsteps.
  static const _stride = 1.3;

  GameView get _view => widget.connection.view!;
  CampusScene get _campus => widget.campus;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    _showNewMessage();
  }

  @override
  void didUpdateWidget(EvacueeView old) {
    super.didUpdateWidget(old);
    _showNewMessage();
    if (!(_view.evacuee?.atTerminal ?? false)) _panelOpen = false;
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _messageTimer?.cancel();
    super.dispose();
  }

  void _showNewMessage() {
    if (_view.messageId == _shownMessage) return;
    _shownMessage = _view.messageId;
    _messageTimer?.cancel();
    _messageTimer = Timer(const Duration(seconds: 9), () {
      if (mounted) setState(() => _messageTimer = null);
    });
  }

  bool _onKey(KeyEvent event) {
    if (!widget.active || event is! KeyDownEvent) return false;
    if (event.physicalKey == PhysicalKeyboardKey.keyE) {
      if (_view.evacuee?.atTerminal ?? false) {
        setState(() => _panelOpen = !_panelOpen);
      }
      return true;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape && _panelOpen) {
      setState(() => _panelOpen = false);
      return true;
    }
    return false;
  }

  void _tick(Duration elapsed, double seconds) {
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

    final usable = widget.active;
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
          : 0
      ..step(seconds);
    final steps = (_walker.walked / _stride).floor();
    if (steps != _steps) {
      _steps = steps;
      playCue(Cue.step);
    }
    _campus.update(
      seconds,
      openDoors: {
        for (final name in _view.openDoors) DoorId.values.byName(name),
      },
      smoke: _view.evacuee?.smokeHere ?? 0,
      puzzleRoom: _view.puzzleRoom == null
          ? null
          : RoomId.values.byName(_view.puzzleRoom!),
      alarm: _view.secondsLeft < 60,
    );
  }

  @override
  Widget build(BuildContext context) {
    _campus.fitTo(
      MediaQuery.sizeOf(context) * MediaQuery.devicePixelRatioOf(context),
    );
    final view = _view;
    final panel = view.evacuee;
    final atTerminal = panel?.atTerminal ?? false;
    final smoke = panel?.smokeHere ?? 0;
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
              cameraBuilder: (_) => _campus.cameraFor(
                x: _walker.x,
                z: _walker.z,
                yaw: _walker.yaw,
                pitch: _walker.pitch,
                walked: _walker.walked,
              ),
              loadingBuilder: (context, progress) =>
                  const _Centered('Loading the campus'),
              errorBuilder: (context, error, retry) => Center(
                child: FilledButton(
                  onPressed: retry,
                  child: const Text('The 3D view did not load. Try again'),
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: ColoredBox(
              color: const Color(0xFF3B3E3C).withValues(alpha: smoke * 0.35),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.topLeft,
                    child: _Objective(view: view),
                  ),
                  Align(
                    alignment: Alignment.topRight,
                    child: _Timer(view: view),
                  ),
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: _Air(air: view.air, smoke: smoke),
                  ),
                  if (atTerminal && !_panelOpen)
                    Align(
                      alignment: const Alignment(0, 0.5),
                      child: FilledButton(
                        onPressed: () => setState(() => _panelOpen = true),
                        child: const Text('Use the screen (E)'),
                      ),
                    ),
                  if (_touch && !_panelOpen)
                    Align(
                      alignment: const Alignment(-1, 0.55),
                      child: _MovePad(onChanged: (value) => _pad = value),
                    ),
                ],
              ),
            ),
          ),
          if (_panelOpen && panel != null)
            PuzzlePanel(
              panel: panel,
              onAnswer: widget.connection.answer,
              onClose: () => setState(() => _panelOpen = false),
              // Explains a wrong choice where it was made.
              notice: _messageTimer != null && !view.messageGood
                  ? MessageBar(view: view)
                  : null,
            )
          else if (_messageTimer != null)
            IgnorePointer(
              child: SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 520),
                    margin: const EdgeInsets.fromLTRB(20, 104, 20, 0),
                    child: MessageBar(view: view),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.headlineSmall!.copyWith(color: Colors.white),
    ),
  );
}

class _Objective extends StatelessWidget {
  const _Objective({required this.view});
  final GameView view;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final goal = switch (view.puzzleRoom) {
      'library' => 'Find the glowing screen in the library.',
      'lab' => 'Find the glowing screen in the computer lab.',
      'cafeteria' => 'Find the glowing screen in the cafeteria.',
      _ => 'Get out. Run to the green assembly point.',
    };
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: _Plate(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              goal,
              style: text.titleMedium!
                  .copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  )
                  .sign,
            ),
            const SizedBox(height: 4),
            Text(
              'WASD to walk. Drag or use the arrow keys to look.',
              style: text.bodyMedium!.copyWith(color: Sign.glow),
            ),
          ],
        ),
      ),
    );
  }
}

class _Timer extends StatelessWidget {
  const _Timer({required this.view});
  final GameView view;

  @override
  Widget build(BuildContext context) => _Plate(
    color: view.secondsLeft < 60 ? Sign.red : null,
    child: Text(
      clock(view.secondsLeft),
      style: Theme.of(context).textTheme.displaySmall!
          .copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontFeatures: steadyDigits,
            height: 1.1,
          )
          .sign,
    ),
  );
}

class _Air extends StatelessWidget {
  const _Air({required this.air, required this.smoke});
  final double air;
  final double smoke;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final falling = smoke > breathableSmoke;
    return _Plate(
      child: SizedBox(
        width: 250,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              falling
                  ? 'Air ${air.round()}%, get out of the smoke'
                  : 'Air ${air.round()}%',
              style: text.titleSmall!
                  .copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontFeatures: steadyDigits,
                  )
                  .sign,
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: air / fullAir,
              minHeight: 10,
              color: falling || air < 40
                  ? Sign.yellow
                  : const Color(0xFF7BE0A8),
              backgroundColor: Colors.white24,
            ),
          ],
        ),
      ),
    );
  }
}

class _Plate extends StatelessWidget {
  const _Plate({required this.child, this.color});
  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    color: color ?? Sign.ink.withValues(alpha: 0.82),
    child: child,
  );
}

/// A thumb pad for phones and tablets.
class _MovePad extends StatefulWidget {
  const _MovePad({required this.onChanged});
  final ValueChanged<Offset> onChanged;

  @override
  State<_MovePad> createState() => _MovePadState();
}

class _MovePadState extends State<_MovePad> {
  static const _radius = 62.0;
  Offset _thumb = Offset.zero;

  void _move(Offset local) {
    final offset = local - const Offset(_radius, _radius);
    final reach = math.min(offset.distance, _radius) / _radius;
    _set(offset.distance == 0 ? Offset.zero : offset / offset.distance * reach);
  }

  void _set(Offset value) {
    setState(() => _thumb = value);
    widget.onChanged(value);
  }

  @override
  void dispose() {
    widget.onChanged(Offset.zero);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onPanDown: (details) => _move(details.localPosition),
    onPanUpdate: (details) => _move(details.localPosition),
    onPanEnd: (_) => _set(Offset.zero),
    onPanCancel: () => _set(Offset.zero),
    child: Container(
      width: _radius * 2,
      height: _radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Sign.ink.withValues(alpha: 0.6),
      ),
      alignment: Alignment(_thumb.dx * 0.7, _thumb.dy * 0.7),
      child: const CircleAvatar(radius: 24, backgroundColor: Sign.glow),
    ),
  );
}
