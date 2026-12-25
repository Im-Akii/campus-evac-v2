import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';

import '../game/talk.dart';
import '../ui/material.dart';
import '../ui/seat_controls.dart';
import '../ui/theme.dart';
import '../ui/touch.dart';

/// The close-up of a screen in the campus, with only what the evacuee may see.
/// It never says which choice looks right: that takes both players.
class Terminal extends StatelessWidget {
  const Terminal({
    super.key,
    required this.device,
    required this.view,
    required this.onChoose,
    required this.onClose,
    required this.onSwitch,
    this.talk,
  });

  final Device device;
  final GameView view;
  final ValueChanged<String> onChoose;
  final VoidCallback onClose;

  /// Null when somebody else holds the other seat.
  final VoidCallback? onSwitch;

  /// Null for somebody playing alone.
  final Talk? talk;

  /// What can be chosen here, in the order of the number keys.
  static List<String> targetsAt(Device device, EvacueePanel? panel) =>
      switch (device.kind) {
        DeviceKind.mailTerminal => [
          for (final email in panel?.emails ?? const <EmailClue>[]) email.id,
        ],
        DeviceKind.computer => [device.id],
        DeviceKind.badgeTerminal => [
          for (final badge in panel?.badges ?? const <BadgeClue>[]) badge.id,
        ],
        DeviceKind.backupRack => [
          for (final drive in panel?.drives ?? const <DriveClue>[]) drive.id,
        ],
        DeviceKind.dutyBoard => [
          for (final row in panel?.duties ?? const <DutyRow>[]) row.person,
        ],
        DeviceKind.broadcastConsole => [
          for (final item in panel?.announcements ?? const <AnnouncementClue>[])
            item.id,
        ],
        DeviceKind.wifiScanner => [
          for (final network in panel?.networks ?? const <NetworkClue>[])
            network.id,
        ],
        DeviceKind.gateTerminal => panel?.suspects ?? const [],
        _ => const [],
      };

  @override
  Widget build(BuildContext context) {
    final panel = view.evacuee;
    final (icon, title, body) = switch (device.kind) {
      DeviceKind.mailTerminal => (
        Icons.mail_outline,
        'Mail terminal',
        _Emails(panel?.emails, panel?.chosen, onChoose),
      ),
      DeviceKind.computer => (
        Icons.computer,
        device.id,
        _Computer(
          device.id,
          panel?.computers
              ?.where((computer) => computer.id == device.id)
              .firstOrNull,
          panel?.chosen,
          onChoose,
        ),
      ),
      DeviceKind.directory => (
        Icons.map_outlined,
        'Campus directory',
        _Routes(panel?.routes),
      ),
      DeviceKind.backupRack => (
        Icons.storage,
        'Backup drives',
        _Drives(panel?.drives, panel?.chosen, onChoose),
      ),
      DeviceKind.dutyBoard => (
        Icons.assignment_ind_outlined,
        'Duty board',
        _Duties(panel?.duties, panel?.chosen, onChoose),
      ),
      DeviceKind.broadcastConsole => (
        Icons.campaign_outlined,
        'Broadcast console',
        _Announcements(panel?.announcements, panel?.chosen, onChoose),
      ),
      DeviceKind.wifiScanner => (
        Icons.wifi_find,
        'Wi-Fi scanner',
        _Networks(panel?.networks, panel?.chosen, onChoose),
      ),
      DeviceKind.gateTerminal => (
        Icons.person_search,
        'Whose account was stolen?',
        _Suspects(
          panel?.suspects,
          panel?.cleared ?? const [],
          panel?.chosen,
          onChoose,
        ),
      ),
      _ => (
        Icons.badge_outlined,
        'Badge terminal',
        _Badges(panel?.badges, panel?.chosen, onChoose),
      ),
    };
    return Stack(
      fit: StackFit.expand,
      children: [
        // A click beside the screen steps away from it.
        GestureDetector(
          onTap: onClose,
          child: ColoredBox(color: Sign.night.withValues(alpha: 0.55)),
        ),
        SafeArea(
          minimum: const EdgeInsets.all(16),
          child: Align(
            alignment: const Alignment(0, 0.35),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: Material(
                color: Sign.paper,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: const BorderSide(color: Sign.green, width: 2),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Header(icon, title, onClose),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
                        child: body,
                      ),
                    ),
                    if (device.kind != DeviceKind.directory || talk != null)
                      _Status(
                        talk: talk,
                        chosen: panel?.chosen,
                        kind: device.kind,
                        next: onSwitch == null
                            ? null
                            : SwitchSeat(view: view, onPressed: onSwitch!),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.icon, this.title, this.onClose);

  final IconData icon;
  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Container(
    color: Sign.panel,
    padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
    child: Row(
      children: [
        Icon(icon, color: Sign.bright, size: 26),
        const SizedBox(width: 12),
        Expanded(child: Text(title, style: strong(21))),
        TextButton.icon(
          onPressed: onClose,
          style: TextButton.styleFrom(foregroundColor: Sign.text),
          icon: const Icon(Icons.close, size: 20),
          label: Text(withKey('Close', 'E')),
        ),
      ],
    ),
  );
}

/// What happens next, at the bottom of a screen.
class _Status extends StatelessWidget {
  const _Status({
    required this.chosen,
    required this.kind,
    this.talk,
    this.next,
  });

  final String? chosen;
  final DeviceKind kind;
  final Talk? talk;

  /// Where somebody playing alone goes after choosing.
  final Widget? next;

  @override
  Widget build(BuildContext context) {
    final waiting = chosen != null;
    final next = talk != null
        ? TalkButton(talk!)
        : waiting
        ? this.next
        : null;
    final below = _isNarrow(context);
    return Container(
      color: waiting ? const Color(0xFFFBE8C6) : const Color(0xFFDDF1E4),
      padding: const EdgeInsets.fromLTRB(20, 11, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 8,
        children: [
          Row(
            spacing: 10,
            children: [
              Icon(
                waiting ? Icons.hourglass_top : Icons.forum_outlined,
                color: Sign.ink,
                size: 20,
              ),
              Expanded(
                child: Text(
                  waiting
                      ? 'You chose $chosen. Tell your warden, who has to '
                            'confirm the same one.'
                      : switch (kind) {
                          DeviceKind.mailTerminal =>
                            'Your warden knows which domains are trusted. '
                                'Read yours out.',
                          DeviceKind.computer =>
                            'Your warden sees how busy each computer is. Say '
                                'what this one is doing.',
                          DeviceKind.directory =>
                            'Your warden saw where each badge was used. '
                                'Say how long each route takes.',
                          DeviceKind.backupRack =>
                            'Your warden knows when the attack began. Later '
                                'backups may be damaged too.',
                          DeviceKind.dutyBoard =>
                            'Your warden sees what each account may use. '
                                'Read out what each job needs.',
                          DeviceKind.broadcastConsole =>
                            'Your warden has the staff list with the real '
                                'numbers. Read yours out.',
                          DeviceKind.wifiScanner =>
                            'Your warden knows where each code belongs. Read '
                                'yours out.',
                          DeviceKind.gateTerminal =>
                            'Your warden\'s logs clear others than yours. Ask '
                                'who is left.',
                          _ =>
                            'Your warden saw where each badge was used. '
                                'Compare with the directory.',
                        },
                  style: strong(15, Sign.ink),
                ),
              ),
              if (!below) ?next,
            ],
          ),
          if (below) ?next,
        ],
      ),
    );
  }
}

/// Whether a screen has only the width of a phone held upright.
bool _isNarrow(BuildContext context) => MediaQuery.sizeOf(context).width < 560;

/// Shown for a moment if the evidence is still on its way.
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Text(
      'Starting up',
      textAlign: TextAlign.center,
      style: strong(18, Sign.faded),
    ),
  );
}

/// One thing to choose. All look the same until the player picks one.
class _Card extends StatelessWidget {
  const _Card({
    required this.number,
    required this.of,
    required this.chosen,
    required this.child,
    required this.action,
    required this.done,
    required this.onPressed,
    this.title,
  });

  /// Puts this beside the number and the button, and the rest below them, so
  /// that the rest has the whole width.
  final Widget? title;
  final int number;

  /// How many there are. A long list sits closer together, so that it fits on
  /// a small screen.
  final int of;
  final bool chosen;
  final Widget child;
  final String action;
  final String done;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final button = _ActionButton(
      chosen: chosen,
      action: action,
      done: done,
      onPressed: onPressed,
    );
    final title = this.title;
    final top = Row(
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFDDF1E4),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text('$number', style: strong(17, Sign.ink)),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(child: title ?? child),
        const SizedBox(width: 12),
        button,
      ],
    );
    return Container(
      margin: EdgeInsets.only(bottom: of > 3 ? 7 : 10),
      padding: EdgeInsets.fromLTRB(14, of > 3 ? 7 : 12, 12, of > 3 ? 7 : 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: chosen ? Sign.green : const Color(0xFFBFD6C8),
          width: chosen ? 2.5 : 1,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: title == null
          ? top
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 5,
              children: [top, child],
            ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.chosen,
    required this.action,
    required this.done,
    required this.onPressed,
    this.icon = Icons.flag_outlined,
  });

  final bool chosen;
  final String action;
  final String done;
  final VoidCallback onPressed;
  final IconData icon;

  @override
  Widget build(BuildContext context) => chosen
      ? FilledButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.check, size: 19),
          label: Text(done),
        )
      : OutlinedButton.icon(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF1B6646),
          ),
          icon: Icon(icon, size: 19),
          label: Text(action),
        );
}

class _Emails extends StatelessWidget {
  const _Emails(this.emails, this.chosen, this.onChoose);

  final List<EmailClue>? emails;
  final String? chosen;
  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) {
    final emails = this.emails;
    if (emails == null) return const _Loading();
    return Column(
      children: [
        for (final (i, email) in emails.indexed)
          _Card(
            number: i + 1,
            of: emails.length,
            chosen: chosen == email.id,
            action: 'Report',
            done: 'Reported',
            title: _isNarrow(context) ? _sender(email) : null,
            onPressed: () => onChoose(email.id),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!_isNarrow(context)) _sender(email),
                // Never broken up, because every letter counts.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    email.senderAddress,
                    style: strong(16, const Color(0xFF1B6646)),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${email.subject}. ${email.preview}',
                  style: plain(14.5, Sign.faded),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

Widget _sender(EmailClue email) =>
    Text(email.senderName, style: strong(17, Sign.ink));

class _Computer extends StatelessWidget {
  const _Computer(this.id, this.computer, this.chosen, this.onChoose);

  final String id;
  final ComputerClue? computer;
  final String? chosen;
  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) {
    final computer = this.computer;
    if (computer == null) return const _Loading();
    final cutOff = chosen == id;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The computer's own screen.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
          decoration: BoxDecoration(
            color: const Color(0xFF0E2A1D),
            border: Border.all(color: Sign.ink, width: 6),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Text('On this screen now', style: plain(14.5, Sign.muted)),
              const SizedBox(height: 6),
              Text(
                computer.activity,
                textAlign: TextAlign.center,
                style: strong(23, Sign.pale),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Icon(Icons.settings_ethernet, color: Sign.ink, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Network switch', style: strong(17, Sign.ink)),
                  Text(
                    cutOff ? 'Pulled. Waiting for the desk.' : 'Connected',
                    style: plain(15, Sign.faded),
                  ),
                ],
              ),
            ),
            _ActionButton(
              chosen: cutOff,
              action: 'Isolate $id',
              done: 'Isolating',
              icon: Icons.link_off,
              onPressed: () => onChoose(id),
            ),
          ],
        ),
      ],
    );
  }
}

class _Badges extends StatelessWidget {
  const _Badges(this.badges, this.chosen, this.onChoose);

  final List<BadgeClue>? badges;
  final String? chosen;
  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) {
    final badges = this.badges;
    if (badges == null) return const _Loading();
    return Column(
      children: [
        for (final (i, badge) in badges.indexed)
          _Card(
            number: i + 1,
            of: badges.length,
            chosen: chosen == badge.id,
            action: 'Revoke',
            done: 'Revoking',
            onPressed: () => onChoose(badge.id),
            child: Wrap(
              spacing: 18,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(badge.id, style: strong(22, Sign.ink)),
                Text(
                  '${badge.holder}, ${badge.job.toLowerCase()}',
                  style: plain(16, Sign.faded),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Drives extends StatelessWidget {
  const _Drives(this.drives, this.chosen, this.onChoose);

  final List<DriveClue>? drives;
  final String? chosen;
  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) {
    final drives = this.drives;
    if (drives == null) return const _Loading();
    return Column(
      children: [
        for (final (i, drive) in drives.indexed)
          _Card(
            number: i + 1,
            of: drives.length,
            chosen: chosen == drive.id,
            action: 'Restore',
            done: 'Restoring',
            onPressed: () => onChoose(drive.id),
            child: Wrap(
              spacing: 18,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(drive.id, style: strong(20, Sign.ink)),
                Text(
                  'Saved at ${drive.made}',
                  style: strong(17, const Color(0xFF1B6646)),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 5,
                  children: [
                    Icon(
                      drive.isComplete ? Icons.check_circle : Icons.cancel,
                      size: 18,
                      color: drive.isComplete
                          ? const Color(0xFF1B6646)
                          : const Color(0xFFA83A2E),
                    ),
                    Text(
                      drive.isComplete ? 'Complete' : 'Failed',
                      style: plain(16, Sign.faded),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Duties extends StatelessWidget {
  const _Duties(this.duties, this.chosen, this.onChoose);

  final List<DutyRow>? duties;
  final String? chosen;
  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) {
    final duties = this.duties;
    if (duties == null) return const _Loading();
    return Column(
      children: [
        for (final (i, row) in duties.indexed)
          _Card(
            number: i + 1,
            of: duties.length,
            chosen: chosen == row.person,
            action: 'Remove access',
            done: 'Removing',
            onPressed: () => onChoose(row.person),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${row.person}, ${row.job}', style: strong(17, Sign.ink)),
                const SizedBox(height: 2),
                Text(
                  'The job needs: ${row.needs.join(', ')}',
                  style: plain(15.5, Sign.faded),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Announcements extends StatelessWidget {
  const _Announcements(this.items, this.chosen, this.onChoose);

  final List<AnnouncementClue>? items;
  final String? chosen;
  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) {
    final items = this.items;
    if (items == null) return const _Loading();
    return Column(
      children: [
        for (final (i, item) in items.indexed)
          _Card(
            number: i + 1,
            of: items.length,
            chosen: chosen == item.id,
            action: 'Play',
            done: 'Playing',
            onPressed: () => onChoose(item.id),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.person}, call back on ${item.phone}',
                  style: strong(17, Sign.ink),
                ),
                const SizedBox(height: 2),
                Text('"${item.text}"', style: plain(15.5, Sign.faded)),
              ],
            ),
          ),
      ],
    );
  }
}

class _Networks extends StatelessWidget {
  const _Networks(this.networks, this.chosen, this.onChoose);

  final List<NetworkClue>? networks;
  final String? chosen;
  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) {
    final networks = this.networks;
    if (networks == null) return const _Loading();
    return Column(
      children: [
        for (final (i, network) in networks.indexed)
          _Card(
            number: i + 1,
            of: networks.length,
            chosen: chosen == network.id,
            action: 'Block',
            done: 'Blocking',
            onPressed: () => onChoose(network.id),
            child: Wrap(
              spacing: 18,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(network.name, style: strong(18, Sign.ink)),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    Text('Code', style: plain(16, Sign.faded)),
                    Text(
                      network.code,
                      style: strong(20, const Color(0xFF1B6646)),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The same four names as on the warden's desk. Whom these logs clear is only
/// known here.
class _Suspects extends StatelessWidget {
  const _Suspects(this.suspects, this.cleared, this.chosen, this.onChoose);

  final List<String>? suspects;
  final List<String> cleared;
  final String? chosen;
  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) {
    final suspects = this.suspects;
    if (suspects == null) return const _Loading();
    return Column(
      children: [
        for (final (i, person) in suspects.indexed)
          _Card(
            number: i + 1,
            of: suspects.length,
            chosen: chosen == person,
            action: 'Lock',
            done: 'Locking',
            onPressed: () => onChoose(person),
            child: Wrap(
              spacing: 16,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(person, style: strong(20, Sign.ink)),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 5,
                  children: [
                    Icon(
                      cleared.contains(person)
                          ? Icons.check_circle
                          : Icons.help_outline,
                      size: 18,
                      color: cleared.contains(person)
                          ? const Color(0xFF1B6646)
                          : Sign.faded,
                    ),
                    Text(
                      cleared.contains(person)
                          ? 'Cleared by your logs'
                          : 'Your logs do not say',
                      style: plain(16, Sign.faded),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// How long each route takes, drawn as a line between two places.
class _Routes extends StatelessWidget {
  const _Routes(this.routes);

  final List<RouteTime>? routes;

  @override
  Widget build(BuildContext context) {
    final routes = this.routes;
    if (routes == null) return const _Loading();
    Widget place(String name) => Container(
      padding: const EdgeInsets.fromLTRB(8, 13, 8, 10),
      decoration: BoxDecoration(
        color: Sign.panel,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(name, textAlign: TextAlign.center, style: strong(17)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Shortest time on foot, in either direction',
          style: strong(17, Sign.ink),
        ),
        const SizedBox(height: 12),
        for (final route in routes)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Expanded(child: place(route.from)),
                SizedBox(
                  width: _isNarrow(context) ? 94 : 164,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(height: 4, color: Sign.green),
                      Container(
                        color: Sign.paper,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            spacing: 4,
                            children: [
                              const Icon(
                                Icons.directions_walk,
                                color: Sign.ink,
                              ),
                              Text(
                                '${route.seconds} s',
                                style: strong(22, Sign.ink),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: place(route.to)),
              ],
            ),
          ),
        Text(
          'Nobody can walk a route faster than this. Compare with what your '
          'warden saw, then use the badge terminal.',
          style: plain(15, Sign.faded),
        ),
      ],
    );
  }
}
