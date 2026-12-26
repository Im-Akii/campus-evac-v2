import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:flutter/foundation.dart' show ValueListenable;

import '../game/voice.dart';
import 'material.dart';
import 'theme.dart';
import 'touch.dart';

/// A dark plate with a thin green edge, readable on top of the 3D view.
class Plate extends StatelessWidget {
  const Plate({
    super.key,
    required this.child,
    this.edge = Sign.green,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
  });

  final Widget child;
  final Color edge;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Sign.night.withValues(alpha: 0.86),
      border: Border.all(color: edge.withValues(alpha: 0.8)),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Padding(padding: padding, child: child),
  );
}

/// A [page] that can scroll, with the buttons that lead on below it. They are
/// always in sight, however small the screen is.
class WayOnBelow extends StatelessWidget {
  const WayOnBelow({super.key, required this.page, required this.wayOn});

  final Widget page;
  final Widget wayOn;

  /// How high the buttons' bar is. What opens on top of the page stays above
  /// it.
  static double get height => usesTouch.value ? 73 : 61;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(child: SafeArea(bottom: false, child: page)),
      Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: Sign.panel,
          border: Border(top: BorderSide(color: Sign.line)),
        ),
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: Container(
              width: 968,
              // One less for the line above it.
              height: height - 1,
              alignment: Alignment.center,
              padding: EdgeInsets.symmetric(
                horizontal: MediaQuery.sizeOf(context).width < 760 ? 12 : 24,
              ),
              child: wayOn,
            ),
          ),
        ),
      ),
    ],
  );
}

/// A key on the keyboard.
class KeyCap extends StatelessWidget {
  const KeyCap(this.label, {super.key, this.color = Sign.bright});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 26),
    padding: const EdgeInsets.fromLTRB(7, 4, 7, 2),
    decoration: BoxDecoration(
      border: Border.all(color: color, width: 1.5),
      borderRadius: BorderRadius.circular(5),
    ),
    child: Text(label, textAlign: TextAlign.center, style: strong(14, color)),
  );
}

/// An icon with a word next to it.
class IconLabel extends StatelessWidget {
  const IconLabel(
    this.icon,
    this.label, {
    super.key,
    required this.color,
    this.size = 15,
  });

  final IconData icon;
  final String label;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, color: color, size: size * 1.25),
      SizedBox(width: size * 0.45),
      Flexible(child: Text(label, style: strong(size, color))),
    ],
  );
}

/// News from the server, shown the same way to both players. It never covers
/// anything that needs a click.
class NoticeCard extends StatelessWidget {
  const NoticeCard(this.notice, {super.key});

  final Notice notice;

  @override
  Widget build(BuildContext context) {
    final color = notice.good ? Sign.bright : Sign.red;
    return Semantics(
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 560),
        padding: const EdgeInsets.fromLTRB(16, 13, 20, 12),
        decoration: BoxDecoration(
          color: Sign.panel.withValues(alpha: 0.96),
          border: Border.all(color: color, width: 1.5),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              notice.good ? Icons.verified_user : Icons.error_outline,
              color: color,
              size: 26,
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(notice.title, style: strong(18, color)),
                  const SizedBox(height: 2),
                  Text(notice.text, style: plain(15.5)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The words of whoever is speaking, for as long as they speak.
class VoiceCaption extends StatelessWidget {
  const VoiceCaption(this.speaking, {super.key});

  final ValueListenable<VoiceLine?> speaking;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ValueListenableBuilder(
      valueListenable: speaking,
      builder: (context, line, _) {
        if (line == null) return const SizedBox.shrink();
        final hacker = line.voice == Voice.hacker;
        // The name of a room is a label, not a sentence.
        final words = line.room?.label ?? line.words;
        return Container(
          constraints: const BoxConstraints(maxWidth: 560),
          padding: const EdgeInsets.fromLTRB(12, 8, 14, 7),
          decoration: BoxDecoration(
            color: Sign.night.withValues(alpha: 0.86),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 9,
            children: [
              Icon(
                hacker ? Icons.record_voice_over : Icons.campaign,
                color: hacker ? Sign.red : Sign.bright,
                size: 20,
                semanticLabel: hacker ? 'The hacker says' : 'School speakers',
              ),
              Flexible(
                child: Text(
                  words,
                  style: strong(15.5, hacker ? Sign.red : Sign.text),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

/// Shows each new notice for a few seconds.
class NoticeHolder extends StatelessWidget {
  const NoticeHolder({super.key, required this.notice});

  final Notice? notice;

  @override
  Widget build(BuildContext context) => Passing(
    id: notice?.id,
    child: notice == null ? null : NoticeCard(notice!),
  );
}

/// Shows its [child] for a few seconds each time there is a new [id], and lets
/// every press through to what is below.
class Passing extends StatefulWidget {
  const Passing({super.key, required this.id, required this.child});

  /// Null when there is nothing to show.
  final int? id;
  final Widget? child;

  @override
  State<Passing> createState() => _PassingState();
}

class _PassingState extends State<Passing> with SingleTickerProviderStateMixin {
  /// Long enough to read the tip at the end of a room.
  static const _time = Duration(seconds: 9);

  late final _life = AnimationController(vsync: this, duration: _time);

  @override
  void initState() {
    super.initState();
    if (widget.id != null) _life.forward();
  }

  @override
  void didUpdateWidget(Passing old) {
    super.didUpdateWidget(old);
    if (widget.id == old.id) return;
    widget.id == null ? _life.reset() : _life.forward(from: 0);
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _life,
      child: widget.child,
      builder: (context, child) {
        if (child == null || !_life.isAnimating) {
          return const SizedBox.shrink();
        }
        // In quickly, out slowly.
        final shown = _life.value < 0.03
            ? _life.value / 0.03
            : ((1 - _life.value) / 0.06).clamp(0.0, 1.0);
        return Opacity(opacity: shown, child: child);
      },
    ),
  );
}
