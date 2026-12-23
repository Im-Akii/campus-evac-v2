import 'package:campus_evac_client/campus_evac_client.dart';

import '../game/sound.dart';
import '../game/talk.dart';
import 'material.dart';
import 'theme.dart';
import 'touch.dart';

/// The buttons to talk, for a hint and for the sound.
class HintAndSound extends StatelessWidget {
  const HintAndSound({
    super.key,
    required this.view,
    required this.onHint,
    this.talk,
    this.small = false,
  });

  final GameView view;
  final VoidCallback onHint;

  /// Null for somebody playing alone, who has nobody to write to.
  final Talk? talk;

  /// Shows only the icons, where there is little space.
  final bool small;

  @override
  Widget build(BuildContext context) {
    final left = view.hintsLeft;
    final hint = withKey('Hint', 'H');
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        if (talk case final talk?) TalkButton(talk, small: small),
        _SeatButton(
          icon: Icons.lightbulb_outline,
          label: left == null ? hint : '$hint, $left left',
          short: small ? '${left ?? ''}' : null,
          onPressed: left == 0 ? null : onHint,
        ),
        ValueListenableBuilder(
          valueListenable: soundOn,
          builder: (context, on, _) => _SeatButton(
            icon: on ? Icons.volume_up : Icons.volume_off,
            label: withKey(on ? 'Sound' : 'Muted', 'M'),
            short: small ? '' : null,
            onPressed: () => soundOn.value = !on,
          ),
        ),
      ],
    );
  }
}

/// Opens the messages. It lights up when the partner wrote something new.
class TalkButton extends StatelessWidget {
  const TalkButton(this.talk, {super.key, this.small = false});

  final Talk talk;

  /// Shows only the icon, where there is little space.
  final bool small;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: talk,
    builder: (context, _) {
      final unread = talk.unread;
      final label = withKey('Talk', 'T');
      return _SeatButton(
        icon: unread > 0 ? Icons.mark_chat_unread : Icons.chat_outlined,
        label: unread > 0 ? '$label, $unread new' : label,
        short: small ? (unread > 0 ? '$unread' : '') : null,
        now: unread > 0,
        onPressed: talk.toggle,
      );
    },
  );
}

/// The way to the other seat, for somebody playing alone. It lights up when
/// that seat is the one to act.
class SwitchSeat extends StatelessWidget {
  const SwitchSeat({super.key, required this.view, required this.onPressed});

  final GameView view;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final evacuee = view.role == PlayerRole.evacuee;
    return _SeatButton(
      icon: evacuee ? Icons.monitor : Icons.directions_run,
      label: withKey(evacuee ? 'Security desk' : 'Evacuee', 'Tab'),
      now: (view.step == MissionStep.authorize) == evacuee,
      onPressed: onPressed,
    );
  }
}

class _SeatButton extends StatelessWidget {
  const _SeatButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.short,
    this.now = false,
  });

  final IconData icon;
  final String label;

  /// What to show next to the icon in place of the label, which can be nothing.
  final String? short;

  /// Whether this is what to press next.
  final bool now;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final short = this.short;
    final style = FilledButton.styleFrom(
      backgroundColor: now ? Sign.amber : Sign.night.withValues(alpha: 0.86),
      foregroundColor: now ? Sign.night : Sign.text,
      side: BorderSide(color: now ? Sign.amber : Sign.green),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      minimumSize: usesTouch.value ? const Size(48, 48) : Size.zero,
      textStyle: strong(15),
    );
    if (short == null) {
      return FilledButton.icon(
        onPressed: onPressed,
        style: style,
        icon: Icon(icon, size: 19),
        label: Text(label),
      );
    }
    return FilledButton(
      onPressed: onPressed,
      style: style,
      child: Semantics(
        label: label,
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Icon(icon, size: 20),
            if (short.isNotEmpty) Text(short),
          ],
        ),
      ),
    );
  }
}
