import 'dart:math' as math;

import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart' show SceneView;

import '../game/game_connection.dart';
import '../game/read_view.dart';
import '../game/sound.dart';
import '../game/talk.dart';
import '../ui/blackout_panel.dart';
import '../ui/floor_plan.dart';
import '../ui/material.dart';
import '../ui/phone_size.dart';
import '../ui/seat_controls.dart';
import '../ui/theme.dart';
import '../ui/touch.dart';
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
  State<WardenDesk> createState() => _WardenDeskState();
}

class _WardenDeskState extends State<WardenDesk> {
  /// The target picked to authorize, for the step it was picked in.
  String? _target;
  (String, MissionStep)? _pickedFor;

  /// What a phone shows, as it has space for one thing at a time.
  _Part _part = _Part.incident;

  GameView get _view => widget.connection.view!;

  /// What the evacuee can be pointed to right now.
  List<Device> get _devices => [
    if (_view.step != MissionStep.secured && _view.step != MissionStep.evacuate)
      for (final device in devicesFor(_view.missionRoom))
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
    // Something new to do, and it is always done there.
    _part = _Part.incident;
  }

  bool _onKey(KeyEvent event) {
    if (!widget.active || event is! KeyDownEvent || isTyping) return false;
    if (_view.step != MissionStep.authorize) return false;
    final targets = _view.warden?.targets ?? const [];
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      // On a button that has the focus, Enter presses that button.
      if (FocusManager.instance.primaryFocus is! FocusScopeNode) return false;
      final target = targets.length == 1 ? targets.single : _target;
      if (target == null) return false;
      _authorize(target);
      return true;
    }
    final number = placeOf(event);
    if (number == null || number >= targets.length) return false;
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

  void _switchPower(PowerZone zone) {
    playCue(Cue.press);
    widget.connection.act(InputType.power, zone.name);
  }

  void _chooseStairs(RoomId stairs) {
    playCue(Cue.press);
    widget.connection.act(InputType.stairs, stairs.name);
  }

  void _authorize(String target) {
    playCue(Cue.scan);
    widget.connection.act(InputType.authorize, target);
  }

  static bool _isOutside(RoomId room) => room.isOutdoors || room == RoomId.gym;

  Widget _blackoutPanel(GameView view) => BlackoutPanel(
    view,
    onPower: _switchPower,
    onStairs: _chooseStairs,
  );

  /// What the plan shows as the way: out of the school on the first level, and
  /// to the next place on the others, once the stairs are chosen.
  static List<Spot> _way(GameView view) {
    if (view.level == Level.lockdown || view.step == MissionStep.evacuate) {
      return wayFrom(
        view.evacueeRoom,
        to: view.level.exitRoom,
        level: view.level,
      );
    }
    if (view.changesFloor && view.safeStairs == null) return const [];
    return wayFrom(
      view.evacueeRoom,
      to: view.headingRoom,
      level: view.level,
      stairs: view.safeStairs,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.active) widget.campus.showCamera();
    final view = _view;
    final map = Center(
      child: FloorPlan(
        level: view.level,
        // The plan follows the team out of the school.
        grounds: view.level.hasHacker && _isOutside(view.headingRoom),
        person: (
          x: view.evacueeX,
          z: view.evacueeZ,
          floor: view.evacueeFloor,
          yaw: view.evacueeYaw,
        ),
        dark: {
          for (final room in RoomId.values)
            if (!view.hasPower(room)) room,
        },
        smoke: {for (final room in RoomId.values) room: view.smokeAt(room)},
        openDoors: view.doors,
        focus: view.headingRoom,
        wayOut: _way(view),
        devices: _devices,
        marks: view.marks.toSet(),
        onMark: _mark,
      ),
    );
    final plan = _Panel(
      child: view.level.hasBlackout
          ? LayoutBuilder(
              builder: (context, box) {
                final power = _blackoutPanel(view);
                return box.hasBoundedHeight
                    ? Column(
                        spacing: 10,
                        children: [
                          Expanded(child: map),
                          power,
                        ],
                      )
                    : Column(spacing: 10, children: [map, power]);
              },
            )
          : map,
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
            final narrow = box.maxWidth < 900 || box.maxHeight < lowHeight;
            final bar = _TopBar(
              view: view,
              narrow: narrow,
              controls: [
                HintAndSound(
                  view: view,
                  onHint: widget.onHint,
                  talk: widget.talk,
                  small: narrow,
                ),
                if (widget.onSwitch case final onSwitch?)
                  SwitchSeat(view: view, onPressed: onSwitch),
              ],
            );
            if (box.maxWidth < 600) {
              return Column(
                children: [
                  bar,
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                      child: _Parts(_part, {
                        // The switches belong to every step in the dark, and
                        // here is space for them.
                        _Part.incident: view.level.hasBlackout
                            ? Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                spacing: 8,
                                children: [
                                  Flexible(child: incident),
                                  _Panel(
                                    padding: const EdgeInsets.all(10),
                                    child: _blackoutPanel(view),
                                  ),
                                ],
                              )
                            : incident,
                        _Part.plan: plan,
                        _Part.camera: camera,
                      }),
                    ),
                  ),
                  _PartBar(
                    _part,
                    parts: _Part.values,
                    onPick: (part) => setState(() => _part = part),
                  ),
                ],
              );
            }
            // A phone on its side: the incident stays, the rest takes turns.
            if (narrow && box.maxWidth > box.maxHeight) {
              final beside = _part == _Part.camera ? _part : _Part.plan;
              return Column(
                children: [
                  bar,
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 8,
                        children: [
                          Expanded(flex: 55, child: incident),
                          Expanded(
                            flex: 45,
                            child: Column(
                              children: [
                                Expanded(
                                  child: _Parts(beside, {
                                    _Part.plan: plan,
                                    _Part.camera: camera,
                                  }),
                                ),
                                _PartBar(
                                  beside,
                                  parts: const [_Part.plan, _Part.camera],
                                  onPick: (part) =>
                                      setState(() => _part = part),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }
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

enum _Part {
  incident(Icons.assignment_outlined, 'Incident'),
  plan(Icons.map_outlined, 'Plan'),
  camera(Icons.videocam_outlined, 'Camera');

  const _Part(this.icon, this.label);
  final IconData icon;
  final String label;
}

/// Shows one part of the desk and keeps the others ready, so the camera does
/// not start again each time.
class _Parts extends StatelessWidget {
  const _Parts(this.shown, this.parts);

  final _Part shown;
  final Map<_Part, Widget> parts;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      for (final MapEntry(key: part, value: child) in parts.entries)
        Offstage(
          offstage: part != shown,
          child: TickerMode(
            enabled: part == shown,
            // The incident is only as high as it needs to be.
            child: part == _Part.incident
                ? Align(alignment: Alignment.topCenter, child: child)
                : child,
          ),
        ),
    ],
  );
}

/// Tabs along the bottom, where a thumb can reach them.
class _PartBar extends StatelessWidget {
  const _PartBar(this.shown, {required this.parts, required this.onPick});

  final _Part shown;
  final List<_Part> parts;
  final ValueChanged<_Part> onPick;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(8),
    child: Row(
      spacing: 8,
      children: [
        for (final part in parts)
          Expanded(
            child: Semantics(
              selected: part == shown,
              child: OutlinedButton.icon(
                onPressed: () => onPick(part),
                style: OutlinedButton.styleFrom(
                  backgroundColor: part == shown ? Sign.raised : null,
                  foregroundColor: part == shown ? Sign.bright : Sign.text,
                  side: BorderSide(
                    color: part == shown ? Sign.bright : Sign.line,
                    width: 1.5,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  minimumSize: const Size(54, 54),
                  textStyle: strong(15),
                ),
                icon: Icon(part.icon, size: 19),
                label: Text(part.label),
              ),
            ),
          ),
      ],
    ),
  );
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
    final free = view.step == MissionStep.evacuate;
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
          Text(free ? 'Way out open' : 'Lockdown', style: strong(17, color)),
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
    // In the dark the picture stops, but it stays ready under the message.
    final isLit = connection.view!.hasPower(room);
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
            TickerMode(
              enabled: isLit,
              child: RepaintBoundary(
                child: ColorFiltered(
                  colorFilter: _grey,
                  child: LayoutBuilder(
                    builder: (context, box) => SceneView(
                      campus.scene,
                      pixelRatio: MediaQuery.devicePixelRatioOf(context),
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
            ),
            if (!isLit)
              _NoPicture(
                'No picture: the ${room.label} is dark.\n'
                'The plan still shows where your partner is.',
              )
            else ...[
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
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: strong(16, Sign.muted),
        ),
      ),
    ),
  );
}
