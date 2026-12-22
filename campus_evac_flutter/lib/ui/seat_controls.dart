import 'package:campus_evac_client/campus_evac_client.dart';

import '../game/sound.dart';
import 'material.dart';
import 'theme.dart';

/// Hints, sound and, for somebody playing alone, the way to the other seat.
class SeatControls extends StatelessWidget {
  const SeatControls({
    super.key,
    required this.view,
    required this.onHint,
    required this.onSwitch,
  });

  final GameView view;
  final VoidCallback onHint;

  /// Null when somebody else holds the other seat.
  final VoidCallback? onSwitch;

  @override
  Widget build(BuildContext context) {
    final left = view.hintsLeft;
    final evacuee = view.role == PlayerRole.evacuee;
    // Shows whose turn it is, for one person in two seats.
    final otherTurn = (view.step == MissionStep.authorize) == evacuee;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        _SmallButton(
          icon: Icons.lightbulb_outline,
          label: left == null ? 'Hint (H)' : 'Hint (H), $left left',
          onPressed: left == 0 ? null : onHint,
        ),
        ValueListenableBuilder(
          valueListenable: soundOn,
          builder: (context, on, _) => _SmallButton(
            icon: on ? Icons.volume_up : Icons.volume_off,
            label: on ? 'Sound (M)' : 'Muted (M)',
            onPressed: () => soundOn.value = !on,
          ),
        ),
        if (onSwitch != null)
          _SmallButton(
            icon: evacuee ? Icons.monitor : Icons.directions_run,
            label: evacuee ? 'Security desk (Tab)' : 'Evacuee (Tab)',
            now: otherTurn,
            onPressed: onSwitch,
          ),
      ],
    );
  }
}

class _SmallButton extends StatelessWidget {
  const _SmallButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.now = false,
  });

  final IconData icon;
  final String label;

  /// Whether this is what to press next.
  final bool now;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: now ? Sign.amber : Sign.night.withValues(alpha: 0.86),
      foregroundColor: now ? Sign.night : Sign.text,
      side: BorderSide(color: now ? Sign.amber : Sign.green),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      minimumSize: Size.zero,
      textStyle: strong(15),
    ),
    icon: Icon(icon, size: 19),
    label: Text(label),
  );
}
