import 'dart:math' as math;

import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter/foundation.dart';

import '../game/read_view.dart';
import '../ui/material.dart';
import '../ui/panels.dart';
import '../ui/seat_controls.dart';
import '../ui/theme.dart';
import '../ui/touch.dart';

/// What the tutorial teaches.
enum Control { walk, look, use }

/// Everything on top of the 3D view: time and air, progress, what to do now,
/// and what the thing in front of the evacuee is for.
class EvacueeHud extends StatelessWidget {
  const EvacueeHud({
    super.key,
    required this.view,
    required this.tried,
    required this.onHint,
    required this.onSwitch,
    required this.prompt,
    required this.promptHeight,
    required this.onUse,
    required this.movePad,
  });

  final GameView view;
  final Set<Control> tried;
  final VoidCallback onHint;

  /// Null when somebody else holds the other seat.
  final VoidCallback? onSwitch;
  final ({String label, bool ready})? prompt;

  /// How far down the view the prompt goes, from 0 to 1.
  final ValueListenable<double> promptHeight;
  final VoidCallback onUse;
  final Widget? movePad;

  /// Whether everything fits in one line along the top.
  static bool _isWide(Size size) => size.width >= 1150;

  /// Whether the buttons are held in two hands, below each other.
  static bool _isUpright(Size size) =>
      size.width < size.height && (size.width < 760 || usesTouch.value);

  /// How much of a view of this [size] the panels take at the top and at the
  /// bottom. Whatever moves over the view stays clear of it.
  static ({double top, double bottom}) edges(Size size) => (
    top: _isWide(size) ? 80 : 124,
    bottom: _isUpright(size) ? 236 : 84,
  );

  @override
  Widget build(BuildContext context) {
    final inSmoke = view.smokeAt(view.evacueeRoom) > breathableSmoke;
    final lowAir = view.air < 30;
    final prompt = this.prompt;
    final size = MediaQuery.sizeOf(context);
    final wide = _isWide(size);
    final small = size.width < 760 || usesTouch.value;
    final hintAndSound = HintAndSound(view: view, onHint: onHint, small: small);
    final switchSeat = onSwitch == null
        ? null
        : SwitchSeat(view: view, onPressed: onSwitch!);
    final tutorial = view.missionRoom == RoomId.foyer ? _Controls(tried) : null;
    final mission = Align(
      alignment: Alignment.bottomLeft,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Mission(view: view),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        if (inSmoke || lowAir)
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  radius: 1.1,
                  colors: [
                    Colors.transparent,
                    (lowAir ? const Color(0xFF6E1512) : const Color(0xFF20302A))
                        .withValues(alpha: 0.75),
                  ],
                  stops: const [0.45, 1],
                ),
              ),
            ),
          ),
        SafeArea(
          minimum: EdgeInsets.all(small ? 10 : 20),
          child: Stack(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: _TimeAndAir(
                            view: view,
                            falling: inSmoke,
                            explain: size.width >= 760,
                          ),
                        ),
                        if (inSmoke)
                          const Plate(
                            edge: Sign.amber,
                            child: IconLabel(
                              Icons.warning_amber,
                              'Smoke. Get to clear air',
                              color: Sign.amber,
                            ),
                          ),
                        if (!wide) ?tutorial,
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: 8,
                    children: [
                      _Progress(view.roomsSecured),
                      if (small)
                        hintAndSound
                      else if (!wide)
                        Row(spacing: 8, children: [hintAndSound, ?switchSeat]),
                    ],
                  ),
                ],
              ),
              if (wide && tutorial != null)
                Align(alignment: Alignment.topCenter, child: tutorial),
              // The pad and the way to the other seat are under the thumbs.
              Align(
                alignment: Alignment.bottomCenter,
                child: _isUpright(size)
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 10,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [?movePad, const Spacer(), ?switchSeat],
                          ),
                          mission,
                        ],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        spacing: 12,
                        children: [
                          ?movePad,
                          Expanded(child: mission),
                          if (small)
                            ?switchSeat
                          else if (wide) ...[
                            hintAndSound,
                            ?switchSeat,
                          ],
                        ],
                      ),
              ),
              if (prompt != null)
                ValueListenableBuilder(
                  valueListenable: promptHeight,
                  builder: (context, height, prompt) => Align(
                    alignment: Alignment(0, height * 2 - 1),
                    child: prompt,
                  ),
                  child: _Prompt(
                    label: prompt.label,
                    ready: prompt.ready,
                    onUse: onUse,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// How many of the three rooms are done.
class _Progress extends StatelessWidget {
  const _Progress(this.secured);
  final int secured;

  @override
  Widget build(BuildContext context) => Plate(
    child: Text.rich(
      TextSpan(
        text: '$secured / 3',
        style: strong(22, Sign.bright),
        children: [TextSpan(text: '  secured', style: strong(18))],
      ),
    ),
  );
}

/// Time and air. The clock waits until the tutorial is over.
class _TimeAndAir extends StatelessWidget {
  const _TimeAndAir({
    required this.view,
    required this.falling,
    required this.explain,
  });

  final GameView view;
  final bool falling;

  /// Says why the clock is not running yet, if there is space for it.
  final bool explain;

  @override
  Widget build(BuildContext context) {
    final late = view.clockRunning && view.secondsLeft < 60;
    final air = airColor(view.air);
    return Plate(
      edge: late || view.air < 30 ? Sign.red : Sign.green,
      child: IntrinsicHeight(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              label: 'Time left',
              child: Text(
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
            ),
            if (!view.clockRunning && explain) ...[
              const SizedBox(width: 8),
              Text('starts at\nthe door', style: plain(12, Sign.muted)),
            ],
            const VerticalDivider(width: 28, color: Sign.green),
            Text('Air ', style: strong(18)),
            Text('${view.air.round()}%', style: strong(22, air)),
            if (falling) Icon(Icons.arrow_downward, color: air, size: 22),
          ],
        ),
      ),
    );
  }
}

/// Green while there is plenty of air, then amber, then red.
Color airColor(double air) => air < 30
    ? Sign.red
    : air < 60
    ? Sign.amber
    : Sign.bright;

/// The one thing to do now, with a hint when it is needed.
class Mission extends StatelessWidget {
  const Mission({super.key, required this.view});

  final GameView view;

  @override
  Widget build(BuildContext context) {
    final done = view.step == MissionStep.secured;
    final card = view.evacuee?.cardId;
    final hint = view.hint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        if (card != null && view.missionRoom == RoomId.foyer)
          Plate(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.badge, color: Sign.bright, size: 24),
                const SizedBox(width: 10),
                Text('Access card ', style: strong(17)),
                Text(card, style: strong(24, Sign.bright)),
              ],
            ),
          ),
        if (hint != null && !done)
          Plate(
            edge: Sign.amber,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.lightbulb_outline,
                  color: Sign.amber,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Flexible(child: Text(hint, style: plain(15.5))),
              ],
            ),
          ),
        Plate(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                done ? Icons.check_box : Icons.check_box_outline_blank,
                color: done ? Sign.bright : Sign.text,
                size: 24,
              ),
              const SizedBox(width: 12),
              Flexible(child: Text(view.objective, style: strong(19))),
            ],
          ),
        ),
      ],
    );
  }
}

/// The controls, ticked off as the player tries them.
class _Controls extends StatelessWidget {
  const _Controls(this.tried);

  final Set<Control> tried;

  @override
  Widget build(BuildContext context) {
    Widget entry(Control control, List<Widget> how, String label) {
      final done = tried.contains(control);
      return Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (done)
            const Icon(Icons.check, color: Sign.bright, size: 20)
          else
            ...how,
          const SizedBox(width: 2),
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              label,
              style: strong(15, done ? Sign.muted : Sign.text),
            ),
          ),
        ],
      );
    }

    List<Widget> keys(List<String> names) => [
      for (final name in names) KeyCap(name),
    ];
    List<Widget> finger(IconData icon) => [
      Icon(icon, color: Sign.bright, size: 20),
    ];
    return Plate(
      child: Wrap(
        spacing: 20,
        runSpacing: 8,
        children: usesTouch.value
            ? [
                entry(Control.walk, finger(Icons.gamepad), 'Pad to walk'),
                entry(Control.look, finger(Icons.swipe), 'Drag to look'),
                entry(Control.use, finger(Icons.touch_app), 'Tap to use'),
              ]
            : [
                entry(Control.walk, keys(['W', 'A', 'S', 'D']), 'to walk'),
                entry(Control.look, keys(['←', '→']), 'or drag to look'),
                entry(Control.use, keys(['E']), 'to use things'),
              ],
      ),
    );
  }
}

/// What the device in front of the evacuee does. It can be tapped as well.
class _Prompt extends StatelessWidget {
  const _Prompt({
    required this.label,
    required this.ready,
    required this.onUse,
  });

  final String label;
  final bool ready;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) => Semantics(
    button: ready,
    child: MouseRegion(
      cursor: ready ? SystemMouseCursors.click : MouseCursor.defer,
      child: GestureDetector(
        onTap: ready ? onUse : null,
        child: Plate(
          edge: ready ? Sign.bright : Sign.line,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (ready) ...[
                if (usesTouch.value)
                  const Icon(Icons.touch_app, color: Sign.bright, size: 24)
                else
                  const KeyCap('E'),
                const SizedBox(width: 12),
              ],
              Flexible(
                child: Text(
                  label,
                  style: strong(20, ready ? Sign.text : Sign.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// A thumb pad for phones and tablets.
class MovePad extends StatefulWidget {
  const MovePad({super.key, required this.onChanged});
  final ValueChanged<Offset> onChanged;

  @override
  State<MovePad> createState() => _MovePadState();
}

class _MovePadState extends State<MovePad> {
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
  Widget build(BuildContext context) => Semantics(
    label: 'Walk',
    container: true,
    child: GestureDetector(
      excludeFromSemantics: true,
      onPanDown: (details) => _move(details.localPosition),
      onPanUpdate: (details) => _move(details.localPosition),
      onPanEnd: (_) => _set(Offset.zero),
      onPanCancel: () => _set(Offset.zero),
      child: Container(
        width: _radius * 2,
        height: _radius * 2,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Sign.night.withValues(alpha: 0.6),
          border: Border.all(color: Sign.green),
        ),
        alignment: Alignment(_thumb.dx * 0.7, _thumb.dy * 0.7),
        child: const CircleAvatar(radius: 24, backgroundColor: Sign.bright),
      ),
    ),
  );
}
