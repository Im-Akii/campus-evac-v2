import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';

import '../ui/floor_plan.dart';
import '../ui/material.dart';
import '../ui/message_bar.dart';
import '../ui/theme.dart';

/// The security desk: the live plan, and the records for the current puzzle.
class WardenDesk extends StatelessWidget {
  const WardenDesk({super.key, required this.view});

  final GameView view;

  @override
  Widget build(BuildContext context) {
    final plan = FloorPlan(
      smokeByRoom: {
        for (final MapEntry(:key, :value)
            in (view.warden?.smokeByRoom ?? const <String, double>{}).entries)
          RoomId.values.byName(key): value,
      },
      openDoors: {
        for (final name in view.openDoors) DoorId.values.byName(name),
      },
      evacueeX: view.evacueeX,
      evacueeZ: view.evacueeZ,
      evacueeYaw: view.evacueeYaw,
      puzzleRoom: view.puzzleRoom == null
          ? null
          : RoomId.values.byName(view.puzzleRoom!),
    );
    final side = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Status(view: view),
        const SizedBox(height: 20),
        _Records(view: view),
        const SizedBox(height: 20),
        MessageBar(view: view),
      ],
    );
    return ColoredBox(
      color: Sign.glow,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => box.maxWidth < 900
              ? ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  children: [side, const SizedBox(height: 20), plan],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Center(child: plan),
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(0, 28, 28, 96),
                        child: side,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.view});
  final GameView view;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final where = roomAt(view.evacueeX, view.evacueeZ)?.label ?? 'a doorway';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          clock(view.secondsLeft),
          style: text.displayLarge!
              .copyWith(
                fontWeight: FontWeight.w900,
                fontFeatures: steadyDigits,
                height: 1,
                color: view.secondsLeft < 60 ? Sign.red : Sign.ink,
              )
              .sign,
        ),
        const SizedBox(width: 24),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Evacuee is in: $where', style: text.titleMedium),
              Text(
                'Their air: ${view.air.round()}%',
                style: text.titleMedium!
                    .copyWith(
                      fontWeight: FontWeight.w800,
                      color: view.air < 40 ? Sign.red : Sign.ink,
                    )
                    .sign,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Records extends StatelessWidget {
  const _Records({required this.view});
  final GameView view;

  @override
  Widget build(BuildContext context) {
    final panel = view.warden;
    final domains = panel?.staffDomains;
    final traffic = panel?.traffic;
    final entries = panel?.entries;
    final (title, hint, child) = switch (null) {
      _ when domains != null => (
        'Real staff email domains',
        'Staff email only ever comes from these. Ask the evacuee to read out '
            'the full address each email came from.',
        _Table(
          rows: [
            for (final domain in domains) [domain],
          ],
        ),
      ),
      _ when traffic != null => (
        'Live network traffic',
        'One lab computer is leaking data. Heavy sending can also be normal '
            'work, so ask what is on each screen.',
        _Table(
          header: const [
            'Computer',
            'Sending to',
            'Sent kb/s',
            'Received kb/s',
          ],
          rows: [
            for (final row in traffic)
              [
                row.address,
                row.destination,
                '${row.sentKbps}',
                '${row.receivedKbps}',
              ],
          ],
        ),
      ),
      _ when entries != null => (
        'Door entry log',
        'One badge has been copied and used in two places. Ask how long it '
            'takes to walk between them.',
        _Table(
          header: const ['Time', 'Badge', 'Door'],
          rows: [
            for (final row in entries) [row.time, row.badge, row.place],
          ],
        ),
      ),
      _ => (
        'Get them outside',
        'Every lock is open. Guide the evacuee through the cafeteria door and '
            'west across the yard to the assembly point.',
        const SizedBox.shrink(),
      ),
    };
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(22),
      color: Sign.board,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: text.headlineSmall!
                .copyWith(fontWeight: FontWeight.w800)
                .sign,
          ),
          const SizedBox(height: 6),
          Text(
            hint,
            style: text.bodyLarge!.copyWith(color: Sign.quiet, height: 1.4),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _Table extends StatelessWidget {
  const _Table({this.header, required this.rows});
  final List<String>? header;
  final List<List<String>> rows;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget cell(String value, TextStyle style) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
      child: Text(value, style: style, softWrap: false),
    );
    final table = Table(
      defaultColumnWidth: const IntrinsicColumnWidth(flex: 1),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      border: const TableBorder(horizontalInside: BorderSide(color: Sign.line)),
      children: [
        if (header != null)
          TableRow(
            children: [
              for (final name in header!)
                cell(name, text.bodyMedium!.copyWith(color: Sign.quiet)),
            ],
          ),
        for (final row in rows)
          TableRow(
            children: [
              for (final value in row)
                cell(
                  value,
                  text.titleMedium!
                      .copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: steadyDigits,
                      )
                      .sign,
                ),
            ],
          ),
      ],
    );
    // Shrinks on a narrow screen rather than breaking an address in two.
    return LayoutBuilder(
      builder: (context, box) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: box.maxWidth),
          child: table,
        ),
      ),
    );
  }
}
