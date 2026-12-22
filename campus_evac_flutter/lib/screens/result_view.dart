import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';

import '../game/read_view.dart';
import '../ui/material.dart';
import '../ui/theme.dart';

/// The report at the end of a game, the same for both players.
class ResultView extends StatelessWidget {
  const ResultView({
    super.key,
    required this.view,
    required this.onAgain,
    required this.onLeave,
  });

  final GameView view;
  final VoidCallback onAgain;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final result = view.result!;
    return ColoredBox(
      color: Sign.night,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 940),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: ColoredBox(
                      color: Sign.paper,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Headline(result, level: view.level),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 20, 24, 22),
                            child: _Report(result),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      FilledButton.icon(
                        onPressed: onAgain,
                        icon: const Icon(Icons.replay),
                        label: const Text('Play again'),
                      ),
                      TextButton(
                        onPressed: onLeave,
                        child: const Text('Leave'),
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

class _Headline extends StatelessWidget {
  const _Headline(this.result, {required this.level});

  final GameResult result;
  final Difficulty level;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 640;
    final played = Text(
      '${level.label} level',
      style: strong(18, Colors.white),
    );
    return Container(
      color: result.escaped ? Sign.green : const Color(0xFF9C3B32),
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 16),
      child: Row(
        spacing: 18,
        children: [
          Icon(
            result.escaped ? Icons.verified_user : Icons.report,
            color: Colors.white,
            size: 50,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.headline,
                  style: strong(narrow ? 27 : 34, Colors.white),
                ),
                Text(result.detail, style: plain(18, Colors.white)),
                if (narrow) ...[const SizedBox(height: 6), played],
              ],
            ),
          ),
          if (!narrow) played,
        ],
      ),
    );
  }
}

class _Report extends StatelessWidget {
  const _Report(this.result);
  final GameResult result;

  @override
  Widget build(BuildContext context) {
    final facts = Wrap(
      spacing: 34,
      runSpacing: 16,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          width: 104,
          padding: const EdgeInsets.fromLTRB(0, 10, 0, 4),
          decoration: BoxDecoration(
            color: Sign.pale,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Text('Grade', style: strong(16, Sign.ink)),
              Text(
                result.grade,
                style: strong(60, Sign.ink).copyWith(height: 1.1),
              ),
            ],
          ),
        ),
        _Fact('Score', '${result.score}', after: ' / 1000'),
        _Fact('Time', clock(result.secondsUsed.toDouble())),
        _Fact('Rooms secured', '${result.roomsSecured}', after: ' / 3'),
        _Fact('Wrong choices', '${result.wrongChoices}'),
        _Fact('Air left', '${result.air}%'),
      ],
    );
    final incidents = _Section(
      'What you stopped',
      [for (final incident in result.incidents) _Incident(incident)],
    );
    final score = _Section(
      'How the score adds up',
      [for (final part in result.scoreParts) _Part(part)],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        facts,
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, box) => box.maxWidth < 680
              ? Column(spacing: 20, children: [incidents, score])
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 34,
                  children: [
                    Expanded(flex: 6, child: incidents),
                    Expanded(flex: 5, child: score),
                  ],
                ),
        ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value, {this.after = ''});

  final String label;
  final String value;
  final String after;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label, style: plain(15.5, Sign.faded)),
      Text.rich(
        TextSpan(
          text: value,
          style: strong(30, Sign.ink),
          children: [
            TextSpan(text: after, style: strong(18, Sign.faded)),
          ],
        ),
      ),
    ],
  );
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.rows);

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(title, style: strong(19, Sign.ink)),
      const SizedBox(height: 6),
      for (final row in rows)
        Container(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Color(0xFFC5DACD))),
          ),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: row,
        ),
    ],
  );
}

class _Incident extends StatelessWidget {
  const _Incident(this.incident);
  final IncidentResult incident;

  @override
  Widget build(BuildContext context) {
    final wrong = incident.wrongChoices;
    final outcome = !incident.contained
        ? 'Not stopped'
        : wrong == 0
        ? 'First try'
        : wrong == 1
        ? '1 wrong choice'
        : '$wrong wrong choices';
    return Row(
      children: [
        Icon(
          incident.contained ? Icons.check_circle : Icons.cancel,
          color: incident.contained ? Sign.green : const Color(0xFF9C3B32),
          size: 25,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(incident.threat, style: strong(17, Sign.ink)),
              Text(incident.skill, style: plain(15, Sign.faded)),
            ],
          ),
        ),
        Text(outcome, style: strong(15.5, Sign.ink)),
      ],
    );
  }
}

class _Part extends StatelessWidget {
  const _Part(this.part);
  final ScorePart part;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(width: 128, child: Text(part.label, style: plain(16, Sign.ink))),
      Expanded(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: part.points / part.outOf,
            minHeight: 9,
            color: Sign.green,
            backgroundColor: const Color(0xFFD5E6DB),
          ),
        ),
      ),
      SizedBox(
        width: 92,
        child: Text(
          '${part.points} / ${part.outOf}',
          textAlign: TextAlign.right,
          style: strong(16, Sign.ink),
        ),
      ),
    ],
  );
}
