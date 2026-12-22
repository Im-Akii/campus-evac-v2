import 'package:campus_evac_client/campus_evac_client.dart';

import '../ui/material.dart';
import '../ui/theme.dart';

class LobbyView extends StatelessWidget {
  const LobbyView({
    super.key,
    required this.view,
    required this.solo,
    required this.onStart,
    required this.onSwap,
    required this.onLeave,
  });

  final GameView view;
  final bool solo;
  final VoidCallback onStart;
  final VoidCallback onSwap;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ready = view.partnerJoined && view.partnerConnected;
    final evacuee = view.role == PlayerRole.evacuee;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!solo) ...[
                Text('Room code', style: text.titleMedium),
                SelectableText(
                  view.code,
                  style: text.displayLarge!
                      .copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 10,
                        fontSize: 88,
                        height: 1.1,
                      )
                      .sign,
                ),
                const SizedBox(height: 4),
                Text(
                  ready
                      ? 'Your partner is here. Get on a call so you can talk.'
                      : 'Give this code to your partner. Waiting for them to '
                            'join.',
                  style: text.titleMedium,
                ),
                const SizedBox(height: 32),
              ],
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                color: Sign.green,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      solo
                          ? 'You hold both seats'
                          : evacuee
                          ? 'You are the evacuee'
                          : 'You are the warden',
                      style: text.headlineSmall!
                          .copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          )
                          .sign,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      solo
                          ? 'Press Tab to move between the evacuee and the '
                                'security desk. The clock runs in both.'
                          : evacuee
                          ? 'You are inside. Find the screen in each room, tell '
                                'your warden what it shows, then choose.'
                          : 'You are at the security desk. You can see the '
                                'smoke, the doors and the logs. Tell the '
                                'evacuee what they mean.',
                      style: text.bodyLarge!.copyWith(
                        color: Colors.white,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Three locked rooms, seven minutes. A wrong choice brings the '
                'smoke closer.',
                style: text.bodyLarge,
              ),
              const SizedBox(height: 28),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  FilledButton(
                    onPressed: ready ? onStart : null,
                    child: const Text('Start the escape'),
                  ),
                  if (!solo)
                    OutlinedButton(
                      onPressed: onSwap,
                      child: const Text('Swap roles'),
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
