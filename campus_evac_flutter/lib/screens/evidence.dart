import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;

import '../game/read_view.dart';
import '../ui/material.dart';
import '../ui/panels.dart';
import '../ui/theme.dart';
import '../ui/touch.dart';

String incidentTitle(RoomId room) => switch (room) {
  RoomId.foyer => 'Locked corridor',
  RoomId.library => 'Fake message in the mail',
  RoomId.lab => 'Suspicious network activity',
  RoomId.cafeteria => 'Copied badge in use',
  RoomId.yard => 'Front doors',
  RoomId.serverRoom => 'Files damaged',
  RoomId.staffRoom => 'Account with too much access',
  RoomId.broadcast => 'Fake announcements',
  RoomId.gym => 'Fake Wi-Fi',
  RoomId.field => 'Gate to the field',
  RoomId.gate => 'Whose account was stolen?',
  _ => room.label,
};

/// The room's incident: what it is, the evidence, and the decision.
class Incident extends StatelessWidget {
  const Incident({
    super.key,
    required this.view,
    required this.target,
    required this.onPick,
    required this.onMark,
    required this.onAuthorize,
  });

  final GameView view;
  final String? target;
  final ValueChanged<String> onPick;
  final ValueChanged<String> onMark;
  final ValueChanged<String> onAuthorize;

  @override
  Widget build(BuildContext context) {
    final done =
        view.step == MissionStep.secured || view.step == MissionStep.evacuate;
    final color = done ? Sign.bright : Sign.amber;
    final hint = view.hint;
    final records = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(
              done ? Icons.verified_user : Icons.warning_amber,
              color: color,
              size: 27,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                incidentTitle(view.missionRoom),
                style: strong(23, color),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${view.roomsSecured} / ${view.level.incidents} secured',
              style: strong(16, Sign.muted),
            ),
          ],
        ),
        const SizedBox(height: 3),
        // When there is something to decide, that is what to do.
        if (view.step != MissionStep.authorize)
          Text(view.objective, style: strong(17)),
        const SizedBox(height: 11),
        Evidence(view: view, onMark: done ? null : onMark),
        if (hint != null && !done) ...[
          const SizedBox(height: 11),
          Row(
            children: [
              const Icon(Icons.lightbulb_outline, color: Sign.amber, size: 20),
              const SizedBox(width: 9),
              Expanded(child: Text(hint, style: plain(15.5))),
            ],
          ),
        ],
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // The records can scroll. The decision always stays in sight.
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
            child: records,
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Decision(
            view: view,
            target: target,
            onPick: onPick,
            onAuthorize: onAuthorize,
          ),
        ),
      ],
    );
  }
}

/// Only the records that belong to the room being worked on.
class Evidence extends StatelessWidget {
  const Evidence({super.key, required this.view, required this.onMark});

  final GameView view;

  /// Null once there is nothing left to point at.
  final ValueChanged<String>? onMark;

  @override
  Widget build(BuildContext context) {
    final panel = view.warden;
    final cards = panel?.cards;
    final domains = panel?.trustedDomains;
    final traffic = panel?.traffic;
    final sightings = panel?.sightings;
    final attackBegan = panel?.attackBegan;
    final accounts = panel?.accounts;
    final contacts = panel?.contacts;
    final accessPoints = panel?.accessPoints;
    final suspects = panel?.suspects;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cards != null) _Cards(cards),
        if (domains != null) _Domains(domains),
        if (traffic != null)
          _Traffic(
            traffic,
            isolated: view.isolatedComputer,
            marks: view.marks,
            onMark: onMark,
          ),
        if (sightings != null) _Sightings(sightings),
        if (attackBegan != null) _Attack(attackBegan),
        if (accounts != null) _Accounts(accounts),
        if (contacts != null) _Contacts(contacts),
        if (accessPoints != null) _AccessPoints(accessPoints),
        if (suspects != null) _Suspects(suspects, panel?.cleared ?? const []),
        // The lab has its mark buttons in the table. Once the evacuee has
        // acted, there is nothing left to find.
        if (traffic == null &&
            onMark != null &&
            view.step != MissionStep.authorize) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final device in devicesFor(view.missionRoom))
                if (device.kind != DeviceKind.accessCard || !view.cardTaken)
                  _MarkButton(
                    ' the ${device.id[0].toLowerCase()}'
                    '${device.id.substring(1)}',
                    marked: view.marks.contains(device.id),
                    onPressed: () => onMark!(device.id),
                  ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Puts a marker in the evacuee's view, or takes it away.
class _MarkButton extends StatelessWidget {
  const _MarkButton(
    this.what, {
    required this.marked,
    required this.onPressed,
  });

  /// What to mark, when that is not clear from where the button is.
  final String what;
  final bool marked;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      foregroundColor: marked ? Sign.amber : Sign.bright,
      side: BorderSide(color: marked ? Sign.amber : Sign.green, width: 1.5),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      minimumSize: Size.zero,
      textStyle: strong(15),
    ),
    icon: Icon(marked ? Icons.place : Icons.place_outlined, size: 18),
    label: Text(marked ? 'Marked$what' : 'Mark$what'),
  );
}

/// A line under a row of records.
const _rule = BoxDecoration(
  border: Border(top: BorderSide(color: Sign.line)),
);

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Text(text, style: plain(14.5, Sign.muted)),
  );
}

class _Cards extends StatelessWidget {
  const _Cards(this.cards);
  final List<AccessCard> cards;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Heading('Emergency cards on record'),
      for (final card in cards)
        Container(
          decoration: _rule,
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              const Icon(Icons.badge_outlined, color: Sign.pale, size: 20),
              const SizedBox(width: 10),
              SizedBox(width: 90, child: Text(card.id, style: strong(18))),
              Expanded(child: Text(card.issuedTo, style: plain(16))),
            ],
          ),
        ),
    ],
  );
}

class _Domains extends StatelessWidget {
  const _Domains(this.domains);
  final List<String> domains;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // A long list goes side by side where there is space for it.
      final columns = domains.length > 3 && box.maxWidth > 480 ? 2 : 1;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Heading('Trusted domains. Real campus mail uses only these.'),
          for (var first = 0; first < domains.length; first += columns)
            Container(
              decoration: _rule,
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  for (var i = first; i < first + columns; i++)
                    Expanded(
                      child: i < domains.length
                          ? _domain(domains[i])
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
        ],
      );
    },
  );

  Widget _domain(String domain) => Row(
    children: [
      const Icon(Icons.check_circle, color: Sign.bright, size: 19),
      const SizedBox(width: 10),
      Expanded(child: Text(domain, style: strong(18))),
    ],
  );
}

class _Traffic extends StatelessWidget {
  const _Traffic(
    this.rows, {
    required this.isolated,
    required this.marks,
    required this.onMark,
  });

  final List<TrafficRow> rows;
  final String? isolated;
  final List<String> marks;
  final ValueChanged<String>? onMark;

  static const _high = 50;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Heading('Traffic leaving each computer'),
      for (final row in rows)
        Container(
          decoration: _rule,
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: _row(row),
        ),
    ],
  );

  Widget _row(TrafficRow row) {
    final cutOff = row.id == isolated;
    final busy = !cutOff && row.megabytes >= _high;
    final color = busy ? Sign.amber : Sign.bright;
    final onMark = this.onMark;
    return Row(
      children: [
        SizedBox(width: 66, child: Text(row.id, style: strong(18))),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: TweenAnimationBuilder(
              tween: Tween(end: cutOff ? 0.0 : row.megabytes / 100),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 15,
                color: color,
                backgroundColor: Sign.night,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 118,
          child: cutOff
              ? Text('Cut off', style: strong(16, Sign.bright))
              : Text(
                  '${row.megabytes} MB/s${busy ? ', high' : ''}',
                  style: strong(16, busy ? Sign.amber : Sign.text),
                ),
        ),
        if (onMark != null)
          SizedBox(
            width: 108,
            child: _MarkButton(
              '',
              marked: marks.contains(row.id),
              onPressed: () => onMark(row.id),
            ),
          ),
      ],
    );
  }
}

/// Where cameras saw each badge, two sightings to a line with the time between
/// them.
class _Sightings extends StatelessWidget {
  const _Sightings(this.sightings);
  final List<BadgeSighting> sightings;

  @override
  Widget build(BuildContext context) {
    final byBadge = <String, List<BadgeSighting>>{};
    for (final sighting in sightings) {
      byBadge.putIfAbsent(sighting.badge, () => []).add(sighting);
    }
    return LayoutBuilder(
      builder: (context, box) {
        // Place and time share a line where there is space for both.
        final oneLine = box.maxWidth > 540;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Heading('Where the door cameras saw each badge'),
            for (final MapEntry(key: badge, value: seen) in byBadge.entries)
              Container(
                decoration: _rule,
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    SizedBox(width: 72, child: Text(badge, style: strong(18))),
                    Expanded(child: _seen(seen.first, oneLine: oneLine)),
                    const Icon(
                      Icons.arrow_forward,
                      color: Sign.muted,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: _seen(seen.last, oneLine: oneLine)),
                    SizedBox(
                      width: 88,
                      child: Text(
                        '${seen.last.second - seen.first.second} s apart',
                        textAlign: TextAlign.right,
                        style: strong(16),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _seen(BadgeSighting sighting, {required bool oneLine}) => Text.rich(
    TextSpan(
      text: sighting.place,
      style: strong(16),
      children: [
        TextSpan(
          text: '${oneLine ? '  ' : '\n'}${sighting.time}',
          style: plain(14, Sign.muted),
        ),
      ],
    ),
  );
}

/// When the attack began, which no drive can tell.
class _Attack extends StatelessWidget {
  const _Attack(this.time);
  final String time;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Heading('From the security log'),
      Container(
        decoration: _rule,
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            const Icon(Icons.history, color: Sign.amber, size: 24),
            const SizedBox(width: 12),
            Text('The attack began at ', style: plain(18)),
            Text(time, style: strong(24, Sign.amber)),
          ],
        ),
      ),
      Text(
        'Anything saved after that may be damaged too.',
        style: plain(15, Sign.muted),
      ),
    ],
  );
}

class _Accounts extends StatelessWidget {
  const _Accounts(this.accounts);
  final List<AccountRow> accounts;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Heading('What each account may use'),
      for (final account in accounts)
        Container(
          decoration: _rule,
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              SizedBox(
                width: 92,
                child: Text(account.person, style: strong(17)),
              ),
              Expanded(
                child: Text(account.allowed.join(', '), style: plain(16)),
              ),
            ],
          ),
        ),
    ],
  );
}

class _Contacts extends StatelessWidget {
  const _Contacts(this.contacts);
  final List<StaffContact> contacts;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Heading('Staff list, with the real numbers'),
      for (final contact in contacts)
        Container(
          decoration: _rule,
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(child: Text(contact.person, style: strong(17))),
              SizedBox(
                width: 58,
                child: Text(contact.phone, style: strong(18)),
              ),
              Icon(
                contact.isOnDuty ? Icons.check_circle : Icons.do_not_disturb_on,
                color: contact.isOnDuty ? Sign.bright : Sign.muted,
                size: 18,
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 66,
                child: Text(
                  contact.isOnDuty ? 'On duty' : 'Off duty',
                  style: plain(15, contact.isOnDuty ? Sign.text : Sign.muted),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

class _AccessPoints extends StatelessWidget {
  const _AccessPoints(this.points);
  final List<AccessPoint> points;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Heading('Where the school\'s access points belong'),
      // Two to a line, so that all of them are in sight.
      for (var first = 0; first < points.length; first += 2)
        Container(
          decoration: _rule,
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              for (final point in points.skip(first).take(2)) ...[
                SizedBox(width: 72, child: Text(point.code, style: strong(18))),
                Expanded(child: Text(point.place, style: plain(16))),
              ],
            ],
          ),
        ),
    ],
  );
}

/// The four suspects, with those that the warden's own logs clear.
class _Suspects extends StatelessWidget {
  const _Suspects(this.suspects, this.cleared);
  final List<String> suspects;
  final List<String> cleared;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Heading('Your logs clear some. Your partner\'s clear others.'),
      for (final person in suspects)
        Container(
          decoration: _rule,
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Icon(
                cleared.contains(person)
                    ? Icons.check_circle
                    : Icons.help_outline,
                color: cleared.contains(person) ? Sign.bright : Sign.muted,
                size: 20,
              ),
              const SizedBox(width: 10),
              SizedBox(width: 112, child: Text(person, style: strong(18))),
              Expanded(
                child: Text(
                  cleared.contains(person)
                      ? 'Cleared by your logs'
                      : 'Your logs do not say',
                  style: plain(
                    16,
                    cleared.contains(person) ? Sign.text : Sign.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

/// A message that looks like it came from the partner. It did not.
class _FakeMessage extends StatelessWidget {
  const _FakeMessage(this.target);
  final String target;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
    decoration: BoxDecoration(
      color: Sign.raised,
      borderRadius: BorderRadius.circular(7),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        const Icon(Icons.chat_bubble, color: Sign.bright, size: 19),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('New message, from "Partner"', style: plain(14, Sign.muted)),
              Text(
                'Changed my mind, it is $target now. Approve it, quick!',
                style: strong(16.5),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Where the warden types the digits that the evacuee reads out.
class _CodeEntry extends StatefulWidget {
  const _CodeEntry({required this.onEnter});
  final ValueChanged<String> onEnter;

  @override
  State<_CodeEntry> createState() => _CodeEntryState();
}

class _CodeEntryState extends State<_CodeEntry> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _enter() {
    if (_code.text.length != 4) return;
    widget.onEnter(_code.text);
    _code.clear();
  }

  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      SizedBox(
        width: 124,
        child: Semantics(
          label: 'Gate code',
          child: TextField(
            controller: _code,
            autofocus: !usesTouch.value,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 4,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: strong(24, Sign.bright).copyWith(letterSpacing: 6),
            decoration: const InputDecoration(
              counterText: '',
              hintText: '0000',
              isDense: true,
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _enter(),
          ),
        ),
      ),
      Flexible(
        child: FilledButton.icon(
          onPressed: _code.text.length == 4 ? _enter : null,
          style: FilledButton.styleFrom(
            backgroundColor: Sign.amber,
            foregroundColor: Sign.night,
          ),
          icon: const Icon(Icons.lock_open, size: 20),
          label: const Text('Open the gate'),
        ),
      ),
    ],
  );
}

/// The warden's half of the action. It opens once the evacuee has done theirs,
/// and asks which target that was: only talking tells.
class Decision extends StatelessWidget {
  const Decision({
    super.key,
    required this.view,
    required this.target,
    required this.onPick,
    required this.onAuthorize,
  });

  final GameView view;
  final String? target;
  final ValueChanged<String> onPick;
  final ValueChanged<String> onAuthorize;

  static ({String waiting, String ask, String button}) _words(
    RoomId room,
  ) => switch (room) {
    RoomId.foyer => (
      waiting: 'When your partner scans the card, you authorize it here.',
      ask: 'Which card did your partner scan?',
      button: 'Authorize card',
    ),
    RoomId.library => (
      waiting: 'When your partner reports a message, you approve it here.',
      ask: 'Which message did your partner report?',
      button: 'Approve quarantine',
    ),
    RoomId.lab => (
      waiting: 'When your partner isolates a computer, you authorize it here.',
      ask: 'Which computer did your partner isolate?',
      button: 'Authorize isolation',
    ),
    RoomId.cafeteria => (
      waiting: 'When your partner revokes a badge, you approve it here.',
      ask: 'Which badge did your partner revoke?',
      button: 'Approve revocation',
    ),
    RoomId.yard => (
      waiting:
          'When your partner is at the front doors, you release them here.',
      ask: 'Your partner is at the front doors.',
      button: 'Approve release',
    ),
    RoomId.serverRoom => (
      waiting: 'When your partner picks a drive, you approve it here.',
      ask: 'Which drive did your partner pick?',
      button: 'Approve restore',
    ),
    RoomId.staffRoom => (
      waiting: 'When your partner removes access, you approve it here.',
      ask: 'Whose access did your partner remove?',
      button: 'Approve removal',
    ),
    RoomId.broadcast => (
      waiting: 'When your partner picks an announcement, you approve it here.',
      ask: 'Which announcement did your partner pick?',
      button: 'Approve broadcast',
    ),
    RoomId.gym => (
      waiting: 'When your partner blocks a network, you approve it here.',
      ask: 'Which network did your partner block?',
      button: 'Approve block',
    ),
    RoomId.field => (
      waiting: 'When your partner reads the code, you enter it here.',
      ask: 'Which four digits are on the gate?',
      button: 'Open the gate',
    ),
    RoomId.gate => (
      waiting: 'When your partner locks an account, you approve it here.',
      ask: 'Whose account did your partner lock?',
      button: 'Approve lock',
    ),
    _ => (
      waiting: 'When your partner has chosen, you approve it here.',
      ask: 'What did your partner choose?',
      button: 'Approve',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final words = _words(view.missionRoom);
    final targets = view.warden?.targets ?? const [];
    final (icon, color, text) = switch (view.step) {
      MissionStep.secured => (
        Icons.check_circle,
        Sign.bright,
        '${view.missionRoom.label} secured',
      ),
      MissionStep.evacuate => (
        Icons.directions_run,
        Sign.bright,
        view.level.hasHacker
            ? 'The main gate is open'
            : 'The front doors are open',
      ),
      MissionStep.authorize => (
        Icons.notification_important,
        Sign.amber,
        words.ask,
      ),
      _ => (Icons.hourglass_empty, Sign.muted, words.waiting),
    };
    final deciding = view.step == MissionStep.authorize;
    // With only one possible target there is nothing to pick.
    final chosen = targets.length == 1 ? targets.single : target;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Sign.night,
        border: Border.all(color: deciding ? Sign.amber : Sign.line),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 21),
              const SizedBox(width: 10),
              Expanded(child: Text(text, style: strong(16.5, color))),
            ],
          ),
          if (view.warden?.fakeMessage case final claim? when deciding) ...[
            const SizedBox(height: 10),
            _FakeMessage(claim),
          ],
          if (deciding && view.missionRoom == RoomId.field) ...[
            const SizedBox(height: 11),
            _CodeEntry(onEnter: onAuthorize),
          ] else if (deciding) ...[
            const SizedBox(height: 11),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (targets.length > 1)
                  for (final (i, id) in targets.indexed)
                    _TargetButton(
                      id,
                      number: i + 1,
                      picked: id == target,
                      onPressed: () => onPick(id),
                    ),
                FilledButton.icon(
                  onPressed: chosen == null ? null : () => onAuthorize(chosen),
                  style: FilledButton.styleFrom(
                    backgroundColor: Sign.amber,
                    foregroundColor: Sign.night,
                  ),
                  icon: const Icon(Icons.verified_user, size: 20),
                  label: usesTouch.value
                      ? Text(words.button)
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 9,
                          children: [
                            Text(words.button),
                            const Icon(Icons.keyboard_return, size: 19),
                          ],
                        ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TargetButton extends StatelessWidget {
  const _TargetButton(
    this.id, {
    required this.number,
    required this.picked,
    required this.onPressed,
  });

  final String id;

  /// The key that picks it.
  final int number;
  final bool picked;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: picked,
    child: OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: picked ? Sign.pale : null,
        foregroundColor: picked ? Sign.night : Sign.text,
        side: BorderSide(color: picked ? Sign.pale : Sign.green, width: 1.5),
        padding: const EdgeInsets.fromLTRB(9, 13, 11, 13),
        minimumSize: Size.zero,
        textStyle: strong(16),
      ),
      icon: usesTouch.value || picked
          ? Icon(
              picked
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 18,
            )
          : ExcludeSemantics(child: KeyCap('$number')),
      label: Text(id),
    ),
  );
}
