import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';

import '../game/read_view.dart';
import 'material.dart';
import 'theme.dart';

/// What the warden does for the evacuee while the power is out: light one part
/// of the school, and say which stairs are safe when there is a floor to
/// change.
class BlackoutPanel extends StatelessWidget {
  const BlackoutPanel(
    this.view, {
    super.key,
    required this.onPower,
    required this.onStairs,
  });

  final GameView view;
  final ValueChanged<PowerZone> onPower;
  final ValueChanged<RoomId> onStairs;

  @override
  Widget build(BuildContext context) {
    final place = view.headingRoom;
    // The part of the school that the evacuee needs light in. One question at a
    // time: until they are on that floor, the light is needed where they are.
    final needed = view.changesFloor || view.hasPower(place)
        ? null
        : zoneOf(place);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 7,
      children: [
        if (view.changesFloor) ...[
          Text(
            view.safeStairs == null
                ? 'Which stairs are safe? Send your partner there:'
                : 'Your partner takes these stairs',
            style: view.safeStairs == null
                ? strong(15.5, Sign.amber)
                : plain(14.5, Sign.muted),
          ),
          Row(
            spacing: 7,
            children: [
              for (final stairs in const [RoomId.westStairs, RoomId.eastStairs])
                _stairsButton(stairs),
            ],
          ),
        ],
        Text(
          needed == null || needed == view.zone
              ? 'Power for one part of the school'
              : 'The ${place.label} is dark. Switch on ${needed.label}:',
          style: needed == null || needed == view.zone
              ? plain(14.5, Sign.muted)
              : strong(15.5, Sign.amber),
        ),
        // The first floor above the ground floor, as on the plan.
        for (final row in const [
          [PowerZone.firstWest, PowerZone.firstEast],
          [PowerZone.groundWest, PowerZone.groundEast],
        ])
          Row(
            spacing: 7,
            children: [
              for (final zone in row)
                _powerButton(zone, isNeeded: zone == needed),
            ],
          ),
      ],
    );
  }

  Widget _stairsButton(RoomId stairs) {
    final smoke = view.smokeAt(stairs);
    return _Switch(
      icon: stairs == view.safeStairs ? Icons.check : Icons.stairs_outlined,
      text: smoke < 0.02
          ? '${stairs.label}, clear'
          : '${stairs.label}, smoke ${(smoke * 100).round()}%',
      semantics: 'Send them to the ${stairs.label}',
      isOn: stairs == view.safeStairs,
      // Both ask for a decision, so neither looks like the right one.
      color: view.safeStairs == null ? Sign.amber : null,
      onPressed: () => onStairs(stairs),
    );
  }

  Widget _powerButton(PowerZone zone, {required bool isNeeded}) {
    final isOn = zone == view.zone;
    final isStarting = isOn && view.powerIn != null;
    return _Switch(
      icon: isOn ? Icons.bolt : Icons.power_settings_new,
      text: isStarting ? 'Starting' : zone.label,
      semantics: isOn ? '${zone.label} has power' : 'Power ${zone.label}',
      isOn: isOn,
      color: isNeeded || isStarting ? Sign.amber : null,
      onPressed: () => onPower(zone),
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch({
    required this.icon,
    required this.text,
    required this.semantics,
    required this.isOn,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String text;
  final String semantics;
  final bool isOn;

  /// Null for the usual colours.
  final Color? color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final edge = color ?? (isOn ? Sign.bright : Sign.line);
    return Expanded(
      child: Semantics(
        selected: isOn,
        child: OutlinedButton.icon(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            backgroundColor: isOn ? Sign.raised : null,
            foregroundColor: color ?? (isOn ? Sign.bright : Sign.text),
            side: BorderSide(color: edge, width: color == null ? 1.5 : 2),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
            minimumSize: const Size(0, 44),
            textStyle: strong(14.5),
          ),
          icon: Icon(icon, size: 17),
          label: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(text, semanticsLabel: semantics),
          ),
        ),
      ),
    );
  }
}
