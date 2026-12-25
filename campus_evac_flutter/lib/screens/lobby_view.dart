import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter/services.dart';

import '../game/browser.dart';
import '../game/read_view.dart';
import '../game/talk.dart';
import '../ui/material.dart';
import '../ui/panels.dart';
import '../ui/phone_size.dart';
import '../ui/seat_controls.dart';
import '../ui/theme.dart';
import '../ui/touch.dart';

/// Where the two players meet, see who does what, and pick a level.
class LobbyView extends StatelessWidget {
  const LobbyView({
    super.key,
    required this.view,
    required this.solo,
    required this.onStart,
    required this.onSwap,
    required this.onLevel,
    required this.onLeave,
    this.talk,
    this.onInvite,
  });

  final GameView view;
  final bool solo;
  final VoidCallback onStart;
  final VoidCallback onSwap;
  final ValueChanged<String> onLevel;
  final VoidCallback onLeave;

  /// Null for somebody playing alone.
  final Talk? talk;

  /// Shares a link to this room, and says whether it was copied. Null where
  /// there is no address to share.
  final Future<bool> Function()? onInvite;

  @override
  Widget build(BuildContext context) {
    final ready = view.partnerJoined && view.partnerConnected;
    final size = MediaQuery.sizeOf(context);
    final narrow = size.width < 760;
    final brief = narrow || isLow(size);
    Widget side(List<Widget> children) => narrow
        ? Column(spacing: 12, children: children)
        : IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [for (final child in children) Expanded(child: child)],
            ),
          );
    final meeting = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (solo)
                Text('You hold both seats', style: strong(34))
              else
                _RoomCode(view.code, onInvite: onInvite, small: brief),
              const SizedBox(height: 12),
              Text(
                solo
                    ? '${usesTouch.value ? 'A button takes you' : 'Press Tab to move'} '
                          'between them. The clock runs in both.'
                    : ready
                    ? 'Your partner is here. Check that you can talk, then '
                          'start.'
                    : 'Send your partner the link, or tell them the code. '
                          'Waiting for them to join.',
                style: plain(18, ready ? Sign.text : Sign.amber),
              ),
              const SizedBox(height: 22),
              side([
                for (final role in PlayerRole.values)
                  _RoleCard(
                    role,
                    mine: solo || role == view.role,
                    brief: brief,
                    status: solo || role == view.role
                        ? 'You'
                        : ready
                        ? 'Your partner'
                        : 'Waiting for a player',
                  ),
              ]),
              if (!solo) ...[
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: onSwap,
                  icon: const Icon(Icons.swap_horiz),
                  label: const Text('Swap roles'),
                ),
              ],
              if (!solo) ...[
                const SizedBox(height: 10),
                _HowToTalk(brief: brief),
              ],
              const SizedBox(height: 20),
              Text('Level', style: strong(18)),
              const SizedBox(height: 10),
              side([
                for (final level in Level.playable)
                  _LevelCard(
                    level,
                    chosen: level == view.level,
                    onPressed: () => onLevel(level.name),
                  ),
              ]),
            ],
          ),
        ),
      ),
    );
    return WayOnBelow(
      page: meeting,
      wayOn: _WayOn(
        onStart: ready ? onStart : null,
        onLeave: onLeave,
        talk: ready ? talk : null,
        narrow: narrow,
      ),
    );
  }
}

/// The buttons at the bottom of the lobby, always in one line.
class _WayOn extends StatelessWidget {
  const _WayOn({
    required this.onStart,
    required this.onLeave,
    required this.talk,
    required this.narrow,
  });

  /// Null while the partner is not there yet.
  final VoidCallback? onStart;
  final VoidCallback onLeave;
  final Talk? talk;
  final bool narrow;

  @override
  Widget build(BuildContext context) {
    final start = FilledButton.icon(
      onPressed: onStart,
      icon: const Icon(Icons.directions_run),
      label: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Text('Start the escape'),
      ),
    );
    return Row(
      spacing: narrow ? 6 : 12,
      children: [
        narrow ? Expanded(child: start) : start,
        if (talk case final talk?) TalkButton(talk, small: narrow),
        if (usesTouch.value && canFillScreen)
          IconButton(
            onPressed: toggleFullScreen,
            tooltip: 'Full screen',
            color: Sign.bright,
            icon: const Icon(Icons.fullscreen, size: 28),
          ),
        narrow
            ? IconButton(
                onPressed: onLeave,
                tooltip: 'Leave',
                color: Sign.bright,
                icon: const Icon(Icons.logout),
              )
            : TextButton(onPressed: onLeave, child: const Text('Leave')),
      ],
    );
  }
}

/// Says that the talking is up to the players. The microphone is never on, so
/// speaking to the screen does nothing.
class _HowToTalk extends StatelessWidget {
  const _HowToTalk({required this.brief});

  /// Says it in one sentence, where there is little space.
  final bool brief;

  @override
  Widget build(BuildContext context) {
    if (brief) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            const Icon(Icons.chat_outlined, color: Sign.bright, size: 20),
            Expanded(
              child: Text(
                'Talk out loud, together or on a call. The game does not '
                'listen. No call? Send messages with the Talk button.',
                style: plain(15.5, Sign.muted),
              ),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Sign.panel,
        border: Border.all(color: Sign.line),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text('How you talk to each other', style: strong(18)),
          for (final (icon, text) in const [
            (
              Icons.call_outlined,
              'Best: sit together, or call each other on the phone or any '
                  'app, and talk out loud. The game does not listen.',
            ),
            (
              Icons.chat_outlined,
              'No call? Use the Talk button. What is on your screen is ready to '
                  'send with one press.',
            ),
          ])
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Icon(icon, color: Sign.bright, size: 21),
                Expanded(child: Text(text, style: plain(16))),
              ],
            ),
        ],
      ),
    );
  }
}

class _RoomCode extends StatefulWidget {
  const _RoomCode(this.code, {required this.onInvite, required this.small});
  final String code;
  final bool small;
  final Future<bool> Function()? onInvite;

  @override
  State<_RoomCode> createState() => _RoomCodeState();
}

class _RoomCodeState extends State<_RoomCode> {
  /// What was copied last, so that its button can say so.
  String? _copied;

  Future<void> _invite() async {
    final copied = await widget.onInvite!();
    if (mounted && copied) setState(() => _copied = 'link');
  }

  void _copyCode() {
    Clipboard.setData(ClipboardData(text: widget.code));
    setState(() => _copied = 'code');
  }

  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 18,
    children: [
      Text('Room code', style: strong(20, Sign.muted)),
      SelectableText(
        widget.code,
        style: strong(widget.small ? 48 : 64, Sign.bright).copyWith(
          letterSpacing: widget.small ? 6 : 9,
          height: 1.15,
        ),
      ),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          if (widget.onInvite != null)
            FilledButton.icon(
              onPressed: _invite,
              icon: Icon(_copied == 'link' ? Icons.check : Icons.link),
              label: Text(
                _copied == 'link'
                    ? 'Link copied'
                    : usesTouch.value
                    ? 'Send link'
                    : 'Copy link',
              ),
            ),
          OutlinedButton.icon(
            onPressed: _copyCode,
            icon: Icon(
              _copied == 'code' ? Icons.check : Icons.copy,
              size: 19,
            ),
            label: Text(_copied == 'code' ? 'Code copied' : 'Copy code'),
          ),
        ],
      ),
    ],
  );
}

class _RoleCard extends StatelessWidget {
  const _RoleCard(
    this.role, {
    required this.mine,
    required this.status,
    required this.brief,
  });

  final PlayerRole role;
  final bool mine;
  final String status;

  /// Explains only the player's own role, where there is little space.
  final bool brief;

  @override
  Widget build(BuildContext context) {
    final (icon, name, job) = switch (role) {
      PlayerRole.evacuee => (
        Icons.directions_run,
        'Evacuee',
        'You are inside. Walk to each room, tell your warden what its screens '
            'say, and act on the right target.',
      ),
      PlayerRole.warden => (
        Icons.monitor,
        'Warden',
        'You run the security desk. Check the records, mark what matters, and '
            'approve what the evacuee does.',
      ),
    };
    return Container(
      padding: EdgeInsets.all(brief ? 14 : 18),
      decoration: BoxDecoration(
        color: mine ? Sign.raised : Sign.panel,
        border: Border.all(
          color: mine ? Sign.bright : Sign.line,
          width: mine ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Sign.bright, size: brief ? 25 : 30),
              const SizedBox(width: 12),
              Text(name, style: strong(brief ? 20 : 24)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  status,
                  textAlign: TextAlign.right,
                  style: strong(16, mine ? Sign.bright : Sign.muted),
                ),
              ),
            ],
          ),
          if (mine || !brief) ...[
            const SizedBox(height: 8),
            Text(job, style: plain(16.5)),
            const SizedBox(height: 8),
            Text(_controls(role), style: plain(15, Sign.muted)),
          ],
        ],
      ),
    );
  }
}

String _controls(PlayerRole role) => switch ((role, usesTouch.value)) {
  (PlayerRole.evacuee, true) =>
    'Left thumb walks, right thumb looks around. Use appears next to things.',
  (PlayerRole.evacuee, false) =>
    'W A S D to walk, Shift to run. Click, then move the mouse to look. E or click to use '
        'things. Escape frees the mouse.',
  (PlayerRole.warden, true) =>
    'Tap to mark and approve. The tabs switch between incident, plan and '
        'camera.',
  (PlayerRole.warden, false) =>
    'Click to mark things. 1 to 5 picks a target, Enter approves it.',
};

class _LevelCard extends StatelessWidget {
  const _LevelCard(
    this.level, {
    required this.chosen,
    required this.onPressed,
  });

  final Level level;
  final bool chosen;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final time = clock(level.seconds);
    final about = switch (level) {
      Level.lockdown =>
        '$time on the ground floor. Hints appear by themselves.',
      Level.blackout => '$time on both floors, with the power out.',
      Level.fightBack =>
        '$time to the main gate. Do not trust your own screens.',
    };
    return Semantics(
      selected: chosen,
      button: true,
      child: Material(
        color: chosen ? Sign.raised : Sign.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: chosen ? Sign.bright : Sign.line,
            width: chosen ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  chosen
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: chosen ? Sign.bright : Sign.muted,
                  size: 21,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Level ${level.number}: ${level.label}',
                        style: strong(18),
                      ),
                      const SizedBox(height: 2),
                      Text(about, style: plain(15, Sign.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
