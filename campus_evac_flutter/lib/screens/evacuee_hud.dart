import 'dart:math' as math;

import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter/foundation.dart';

import '../game/read_view.dart';
import '../ui/material.dart';
import '../ui/panels.dart';
import '../ui/theme.dart';

/// What the tutorial teaches.
enum Control { walk, look, use }

/// Everything on top of the 3D view: time and air, progress, what to do now,
/// and what the thing in front of the evacuee is for.
class EvacueeHud extends StatelessWidget {
  const EvacueeHud({
    super.key,
    required this.view,
    required this.controls,
    required this.tried,
    required this.prompt,
    required this.promptHeight,
    required this.onUse,
    required this.movePad,
  });

  final GameView view;

  /// Hints, sound and the way to the other seat.
  final Widget controls;
  final Set<Control> tried;
  final ({String label, bool ready})? prompt;

  /// How far down the view the prompt goes, from 0 to 1.
  final ValueListenable<double> promptHeight;
  final VoidCallback onUse;
  final Widget? movePad;

  @override
  Widget build(BuildContext context) {
    final inSmoke = view.smokeAt(view.evacueeRoom) > breathableSmoke;
    final lowAir = view.air < 30;
    final prompt = this.prompt;
    final width = MediaQuery.sizeOf(context).width;
    final narrow = width < 760;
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
          minimum: EdgeInsets.all(narrow ? 10 : 20),
          child: Stack(
            children: [
              Align(
                alignment: Alignment.topLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    _TimeAndAir(view: view, falling: inSmoke),
                    if (inSmoke)
                      const Plate(
                        edge: Sign.amber,
                        child: IconLabel(
                          Icons.warning_amber,
                          'Smoke. Get to clear air',
                          color: Sign.amber,
                        ),
                      ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.topRight,
                child: Plate(
                  child: Text.rich(
                    TextSpan(
                      text: '${view.roomsSecured} / 3',
                      style: strong(22, Sign.bright),
                      children: [
                        TextSpan(text: '  secured', style: strong(18)),
                      ],
                    ),
                  ),
                ),
              ),
              if (view.missionRoom == RoomId.foyer && !narrow)
                Align(
                  alignment: Alignment.topCenter,
                  child: _Controls(tried),
                ),
              Align(
                alignment: Alignment.bottomLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Mission(view: view),
                ),
              ),
              // Beside what to do now, or below the progress without the space.
              Align(
                alignment: width < 1100
                    ? const Alignment(1, -0.8)
                    : Alignment.bottomRight,
                child: controls,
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
              if (movePad != null)
                Align(alignment: const Alignment(-1, 0.45), child: movePad),
            ],
          ),
        ),
      ],
    );
  }
}

/// Time and air. The clock waits until the tutorial is over.
class _TimeAndAir extends StatelessWidget {
  const _TimeAndAir({required this.view, required this.falling});

  final GameView view;
  final bool falling;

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
            if (!view.clockRunning) ...[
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
    Widget entry(List<String> keys, String label, Control control) {
      final done = tried.contains(control);
      return Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (done)
            const Icon(Icons.check, color: Sign.bright, size: 20)
          else
            for (final key in keys) KeyCap(key),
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

    return Plate(
      child: Wrap(
        spacing: 20,
        runSpacing: 8,
        children: [
          entry(const ['W', 'A', 'S', 'D'], 'to walk', Control.walk),
          entry(const ['←', '→'], 'or drag to look', Control.look),
          entry(const ['E'], 'to use things', Control.use),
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
              if (ready) ...[const KeyCap('E'), const SizedBox(width: 12)],
              Text(label, style: strong(20, ready ? Sign.text : Sign.muted)),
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
        color: Sign.night.withValues(alpha: 0.6),
        border: Border.all(color: Sign.green),
      ),
      alignment: Alignment(_thumb.dx * 0.7, _thumb.dy * 0.7),
      child: const CircleAvatar(radius: 24, backgroundColor: Sign.bright),
    ),
  );
}
