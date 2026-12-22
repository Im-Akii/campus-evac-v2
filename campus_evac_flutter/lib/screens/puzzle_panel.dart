import 'package:campus_evac_client/campus_evac_client.dart';

import '../ui/material.dart';
import '../ui/theme.dart';

/// The room's screen, up close. The evacuee picks one option here, but needs
/// the warden's records to know which.
class PuzzlePanel extends StatefulWidget {
  const PuzzlePanel({
    super.key,
    required this.panel,
    required this.onAnswer,
    required this.onClose,
    this.notice,
  });

  final EvacueePanel panel;

  /// The latest news, shown above the clues.
  final Widget? notice;
  final ValueChanged<String> onAnswer;
  final VoidCallback onClose;

  @override
  State<PuzzlePanel> createState() => _PuzzlePanelState();
}

class _PuzzlePanelState extends State<PuzzlePanel> {
  String? _picked;

  @override
  Widget build(BuildContext context) {
    final panel = widget.panel;
    final emails = panel.emails;
    final computers = panel.computers;
    final badges = panel.badges;
    final text = Theme.of(context).textTheme;

    final String title;
    final String hint;
    final String action;
    final List<(String, Widget)> options;
    if (emails != null) {
      title = 'Library inbox';
      hint =
          'One of these emails let the hacker in. Read each sender address to '
          'your warden.';
      action = 'Report this email';
      options = [
        for (final email in emails)
          (
            email.id,
            _Option(
              title: email.subject,
              lines: [
                'From ${email.senderName}',
                email.senderAddress,
                email.body,
              ],
              strongLine: 1,
            ),
          ),
      ];
    } else if (computers != null) {
      title = 'Computer lab';
      hint =
          'One computer is infected and is locking the doors. Tell your warden '
          'each address and what the screen shows.';
      action = 'Isolate this computer';
      options = [
        for (final pc in computers)
          (
            pc.id,
            _Option(
              title: pc.label,
              lines: [pc.address, pc.screen],
              strongLine: 0,
            ),
          ),
      ];
    } else if (badges != null) {
      title = 'Badge control';
      hint =
          'One badge is a copy. Your warden can see when each badge was used. '
          'You can see how long each walk takes.';
      action = 'Revoke this badge';
      options = [
        for (final badge in badges)
          (
            badge.id,
            _Option(
              title: badge.id,
              lines: ['${badge.holder}, ${badge.job.toLowerCase()}'],
            ),
          ),
      ];
    } else {
      return const SizedBox.shrink();
    }
    // New clues arrive after a wrong choice, so an old pick may be gone.
    final picked = options.any((o) => o.$1 == _picked) ? _picked : null;

    return ColoredBox(
      color: Sign.night.withValues(alpha: 0.7),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Container(
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.all(26),
            color: Sign.board,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.notice case final notice?)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: SizedBox(width: double.infinity, child: notice),
                    ),
                  Text(
                    title,
                    style: text.headlineMedium!
                        .copyWith(
                          fontWeight: FontWeight.w800,
                        )
                        .sign,
                  ),
                  const SizedBox(height: 6),
                  Text(hint, style: text.bodyLarge!.copyWith(height: 1.4)),
                  const SizedBox(height: 18),
                  for (final (id, option) in options)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _Pick(
                        picked: id == picked,
                        onTap: () => setState(() => _picked = id),
                        child: option,
                      ),
                    ),
                  if (panel.walkTimes case final walks?) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Walking times on the wall map',
                      style: text.titleMedium!
                          .copyWith(
                            fontWeight: FontWeight.w800,
                          )
                          .sign,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 28,
                      runSpacing: 6,
                      children: [
                        for (final walk in walks)
                          SizedBox(
                            width: 320,
                            child: Text(
                              '${walk.from} to ${walk.to}: '
                              '${walk.minutes} min',
                              style: text.bodyLarge!.copyWith(
                                fontFeatures: steadyDigits,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      FilledButton(
                        onPressed: picked == null
                            ? null
                            : () {
                                widget.onAnswer(picked);
                                setState(() => _picked = null);
                              },
                        child: Text(action),
                      ),
                      TextButton(
                        onPressed: widget.onClose,
                        child: const Text('Step back (Esc)'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pick extends StatelessWidget {
  const _Pick({required this.picked, required this.onTap, required this.child});
  final bool picked;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: picked,
    child: Material(
      color: picked ? Sign.glow : Colors.white,
      shape: Border.all(
        color: picked ? Sign.green : Sign.line,
        width: picked ? 3 : 1,
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(picked ? 12 : 14),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    ),
  );
}

class _Option extends StatelessWidget {
  const _Option({required this.title, required this.lines, this.strongLine});
  final String title;
  final List<String> lines;
  final int? strongLine;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: text.titleMedium!.copyWith(fontWeight: FontWeight.w800).sign,
        ),
        for (final (i, line) in lines.indexed)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              line,
              style: text.bodyLarge!
                  .copyWith(
                    fontWeight: i == strongLine ? FontWeight.w700 : null,
                    fontFeatures: steadyDigits,
                  )
                  .sign,
            ),
          ),
      ],
    );
  }
}
