import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter/services.dart';

import '../game/read_view.dart';
import '../ui/material.dart';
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
    required this.onDifficulty,
    required this.onLeave,
  });

  final GameView view;
  final bool solo;
  final VoidCallback onStart;
  final VoidCallback onSwap;
  final ValueChanged<String> onDifficulty;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final ready = view.partnerJoined && view.partnerConnected;
    final narrow = MediaQuery.sizeOf(context).width < 760;
    Widget side(List<Widget> children) => narrow
        ? Column(spacing: 12, children: children)
        : IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [for (final child in children) Expanded(child: child)],
            ),
          );
    return Center(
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
                _RoomCode(view.code),
              const SizedBox(height: 4),
              Text(
                solo
                    ? '${usesTouch.value ? 'A button takes you' : 'Press Tab to move'} '
                          'between them. The clock runs in both.'
                    : ready
                    ? 'Your partner is here. Get on a call so you can talk.'
                    : 'Give this code to your partner. Waiting for them to '
                          'join.',
                style: plain(18, ready ? Sign.text : Sign.amber),
              ),
              const SizedBox(height: 22),
              side([
                for (final role in PlayerRole.values)
                  _RoleCard(
                    role,
                    mine: solo || role == view.role,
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
              const SizedBox(height: 20),
              Text('Level', style: strong(18)),
              const SizedBox(height: 10),
              side([
                for (final level in Difficulty.values)
                  _LevelCard(
                    level,
                    chosen: level == view.level,
                    onPressed: () => onDifficulty(level.name),
                  ),
              ]),
              const SizedBox(height: 26),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  FilledButton.icon(
                    onPressed: ready ? onStart : null,
                    icon: const Icon(Icons.directions_run),
                    label: const Text('Start the escape'),
                  ),
                  TextButton(onPressed: onLeave, child: const Text('Leave')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoomCode extends StatelessWidget {
  const _RoomCode(this.code);
  final String code;

  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 18,
    children: [
      Text('Room code', style: strong(20, Sign.muted)),
      SelectableText(
        code,
        style: strong(64, Sign.bright).copyWith(
          letterSpacing: 9,
          height: 1.15,
        ),
      ),
      OutlinedButton.icon(
        onPressed: () => Clipboard.setData(ClipboardData(text: code)),
        icon: const Icon(Icons.copy, size: 19),
        label: const Text('Copy'),
      ),
    ],
  );
}

class _RoleCard extends StatelessWidget {
  const _RoleCard(this.role, {required this.mine, required this.status});

  final PlayerRole role;
  final bool mine;
  final String status;

  @override
  Widget build(BuildContext context) {
    final (icon, name, job) = switch (role) {
      PlayerRole.evacuee => (
        Icons.directions_run,
        'Evacuee',
        'You are inside. Walk to each room, read its screens out loud, and '
            'act on the right target.',
      ),
      PlayerRole.warden => (
        Icons.monitor,
        'Warden',
        'You run the security desk. Check the records, mark what matters, and '
            'approve what the evacuee does.',
      ),
    };
    return Container(
      padding: const EdgeInsets.all(18),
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
              Icon(icon, color: Sign.bright, size: 30),
              const SizedBox(width: 12),
              Text(name, style: strong(24)),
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
          const SizedBox(height: 8),
          Text(job, style: plain(16.5)),
        ],
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard(
    this.level, {
    required this.chosen,
    required this.onPressed,
  });

  final Difficulty level;
  final bool chosen;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final time = clock(level.seconds);
    final about = switch (level) {
      Difficulty.recruit => '$time, slow smoke. Hints appear by themselves.',
      Difficulty.standard => '$time, faster smoke. Hints when you ask.',
      Difficulty.specialist => '$time, fast smoke. Two hints in all.',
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
                      Text(level.label, style: strong(18)),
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
