import 'dart:math' as math;

import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart' show SceneView;

import '../game/game_connection.dart';
import '../game/read_view.dart';
import '../game/sound.dart';
import '../ui/floor_plan.dart';
import '../ui/material.dart';
import '../ui/seat_controls.dart';
import '../ui/theme.dart';
import '../world/campus_scene.dart';
import 'evacuee_hud.dart' show airColor;
import 'evidence.dart';

/// The security desk: the live plan, the camera, and the incident with only
/// the records and buttons that matter for it.
class WardenDesk extends StatefulWidget {
  const WardenDesk({
    super.key,
    required this.connection,
    required this.campus,
    required this.active,
    required this.onHint,
    required this.onSwitch,
  });

  final GameConnection connection;
  final CampusScene campus;

  /// False while the same person is looking at the other seat.
  final bool active;
  final VoidCallback onHint;

  /// Null when somebody else holds the other seat.
  final VoidCallback? onSwitch;

  @override
  State<WardenDesk> createState() => _WardenDeskState();
}

class _WardenDeskState extends State<WardenDesk> {
  /// The target picked to authorize, for the step it was picked in.
  String? _target;
  (String, MissionStep)? _pickedFor;

  GameView get _view => widget.connection.view!;

  /// What the evacuee can be pointed to right now.
  List<Device> get _devices => [
    if (_view.step != MissionStep.secured && _view.step != MissionStep.evacuate)
      for (final device in devicesIn(_view.missionRoom))
        if (device.kind != DeviceKind.accessCard || !_view.cardTaken) device,
  ];

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    _forgetOldTarget();
  }

  @override
  void didUpdateWidget(WardenDesk old) {
    super.didUpdateWidget(old);
    _forgetOldTarget();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    super.dispose();
  }

  void _forgetOldTarget() {
    final now = (_view.mission, _view.step);
    if (now == _pickedFor) return;
    _pickedFor = now;
    _target = null;
  }

  bool _onKey(KeyEvent event) {
    if (!widget.active || event is! KeyDownEvent) return false;
    if (_view.step != MissionStep.authorize) return false;
    final number = const [
      PhysicalKeyboardKey.digit1,
      PhysicalKeyboardKey.digit2,
      PhysicalKeyboardKey.digit3,
      PhysicalKeyboardKey.digit4,
      PhysicalKeyboardKey.digit5,
    ].indexOf(event.physicalKey);
    final targets = _view.warden?.targets ?? const [];
    if (number < 0 || number >= targets.length) return false;
    _pick(targets[number]);
    return true;
  }

  void _pick(String target) {
    playCue(Cue.press);
    setState(() => _target = target);
  }

  void _mark(String device) {
    playCue(Cue.press);
    widget.connection.act(InputType.mark, device);
  }

  void _authorize(String target) {
    playCue(Cue.scan);
    widget.connection.act(InputType.authorize, target);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.active) widget.campus.showCamera();
    final view = _view;
    final plan = _Panel(
      child: Center(
        child: FloorPlan(
          person: (x: view.evacueeX, z: view.evacueeZ, yaw: view.evacueeYaw),
          smoke: {for (final room in RoomId.values) room: view.smokeAt(room)},
          openDoors: view.doors,
          focus: view.step == MissionStep.evacuate ? null : view.missionRoom,
          wayOut: wayOutFrom(view.evacueeRoom),
          devices: _devices,
          marks: view.marks.toSet(),
          onMark: _mark,
        ),
      ),
    );
    final camera = _Camera(
      connection: widget.connection,
      campus: widget.campus,
    );
    final incident = _Panel(
      padding: EdgeInsets.zero,
      child: Incident(
        view: view,
        target: _target,
        onPick: _pick,
        onMark: _mark,
        onAuthorize: _authorize,
      ),
    );
    return ColoredBox(
      color: Sign.night,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final narrow = box.maxWidth < 900;
            final bar = _TopBar(
              view: view,
              narrow: narrow,
              controls: [
                HintAndSound(view: view, onHint: widget.onHint, small: narrow),
                if (widget.onSwitch case final onSwitch?)
                  SwitchSeat(view: view, onPressed: onSwitch),
              ],
            );
            if (narrow) {
              return Column(
                children: [
                  bar,
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(10),
                      children: [
                        incident,
                        const SizedBox(height: 10),
                        plan,
                        const SizedBox(height: 10),
                        AspectRatio(aspectRatio: 1.5, child: camera),
                      ],
                    ),
                  ),
                ],
              );
            }
            const gap = 12.0;
            return Column(
              children: [
                bar,
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(gap),
                    child: Row(
                      spacing: gap,
                      children: [
                        Expanded(flex: 48, child: plan),
                        Expanded(
                          flex: 52,
                          child: LayoutBuilder(
                            builder: (context, side) => Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: gap,
                              children: [
                                Expanded(child: camera),
                                // The incident takes the room it needs, and
                                // the camera gets the rest.
                                ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxHeight: side.maxHeight * 0.8,
                                  ),
                                  child: incident,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Sign.panel,
      border: Border.all(color: Sign.green.withValues(alpha: 0.7)),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Padding(padding: padding, child: child),
  );
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.view,
    required this.narrow,
    required this.controls,
  });

  final GameView view;
  final bool narrow;
  final List<Widget> controls;

  @override
  Widget build(BuildContext context) {
    final free = view.doors.contains(DoorId.yardGate);
    final late = view.clockRunning && view.secondsLeft < 60;
    final color = free ? Sign.bright : Sign.amber;
    final state = Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 14, 6),
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1.5),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Icon(
            free ? Icons.lock_open : Icons.warning_amber,
            color: color,
            size: 20,
          ),
          Text(free ? 'Gate open' : 'Lockdown', style: strong(17, color)),
        ],
      ),
    );
    final time = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Text(
          clock(view.secondsLeft),
          style: strong(
            26,
            late
                ? Sign.red
                : view.clockRunning
                ? Sign.text
                : Sign.muted,
          ),
        ),
        if (!view.clockRunning && !narrow)
          Text('starts at\nthe door', style: plain(12, Sign.muted)),
      ],
    );
    final air = Text.rich(
      TextSpan(
        text: 'Air ',
        style: strong(18),
        children: [
          TextSpan(
            text: '${view.air.round()}%',
            style: strong(22, airColor(view.air)),
          ),
        ],
      ),
    );
    final partner = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Icon(
          view.partnerConnected ? Icons.circle : Icons.sync_problem,
          size: view.partnerConnected ? 12 : 18,
          color: view.partnerConnected ? Sign.bright : Sign.amber,
        ),
        Text(
          view.partnerConnected ? 'Connected' : 'Reconnecting',
          style: strong(16),
        ),
      ],
    );
    return Container(
      padding: EdgeInsets.symmetric(horizontal: narrow ? 12 : 18, vertical: 9),
      decoration: const BoxDecoration(
        color: Sign.panel,
        border: Border(bottom: BorderSide(color: Sign.green)),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          if (narrow) {
            return SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 14,
                runSpacing: 8,
                children: [
                  if (box.maxWidth > 700) state,
                  time,
                  air,
                  partner,
                  ...controls,
                ],
              ),
            );
          }
          return Row(
            children: [
              if (box.maxWidth > 1120) ...[
                Text('Campus Security', style: strong(23)),
                const _Divider(),
              ],
              state,
              const _Divider(),
              time,
              const _Divider(),
              air,
              const _Divider(),
              partner,
              const Spacer(),
              for (final control in controls) ...[
                const SizedBox(width: 8),
                control,
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) => Container(
    width: 1,
    height: 30,
    margin: const EdgeInsets.symmetric(horizontal: 18),
    color: Sign.line,
  );
}

/// What the security camera sees in the evacuee's room: the same 3D campus, in
/// the same state, drawn slowly and in grey.
class _Camera extends StatelessWidget {
  const _Camera({required this.connection, required this.campus});

  final GameConnection connection;
  final CampusScene campus;

  static const _grey = ColorFilter.matrix([
    0.24, 0.62, 0.10, 0, 0, //
    0.24, 0.62, 0.10, 0, 4,
    0.24, 0.62, 0.10, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final room = connection.view!.evacueeRoom;
    Widget label(List<Widget> children) => Container(
      margin: const EdgeInsets.all(9),
      padding: const EdgeInsets.fromLTRB(9, 6, 11, 4),
      decoration: BoxDecoration(
        color: Sign.night.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 7,
        children: children,
      ),
    );
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border.all(color: Sign.green.withValues(alpha: 0.7)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: ColorFiltered(
                colorFilter: _grey,
                child: LayoutBuilder(
                  builder: (context, box) => SceneView(
                    campus.scene,
                    maxFrameRate: cameraFrameRate,
                    onTick: (_, seconds) {
                      final view = connection.view!;
                      campus.update(
                        seconds,
                        view,
                        room: view.evacueeRoom,
                        throughCamera: true,
                      );
                    },
                    cameraBuilder: (_) => campus.securityCamera(
                      connection.view!.evacueeRoom,
                      aspect: box.maxWidth / math.max(1, box.maxHeight),
                    ),
                    loadingBuilder: (context, progress) =>
                        const _NoPicture('Camera starting'),
                    errorBuilder: (context, error, retry) => const _NoPicture(
                      'Camera offline. The plan still shows where they are.',
                    ),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.topLeft,
              child: label([
                const Icon(Icons.videocam, color: Sign.pale, size: 19),
                Text(
                  'Camera ${cameraIn(room).number}, ${room.label}',
                  style: strong(16),
                ),
              ]),
            ),
            Align(
              alignment: Alignment.topRight,
              child: label([
                const Icon(Icons.circle, color: Sign.bright, size: 11),
                Text('Live', style: strong(15)),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoPicture extends StatelessWidget {
  const _NoPicture(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Sign.night,
    child: Center(child: Text(text, style: strong(16, Sign.muted))),
  );
}
