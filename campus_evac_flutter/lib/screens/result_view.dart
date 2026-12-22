import 'package:campus_evac_client/campus_evac_client.dart';

import '../ui/material.dart';
import '../ui/theme.dart';

class ResultView extends StatelessWidget {
  const ResultView({
    super.key,
    required this.result,
    required this.onAgain,
    required this.onLeave,
  });

  final GameResult result;
  final VoidCallback onAgain;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = result.escaped ? Colors.white : Sign.ink;
    final facts = {
      'Time inside': clock(result.secondsUsed.toDouble()),
      'Rooms solved': '${result.puzzlesSolved} of 3',
      'Wrong choices': '${result.wrongAnswers}',
      'Team score': '${result.score}',
    };
    return ColoredBox(
      color: result.escaped ? Sign.green : Sign.glow,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.headline,
                  style: text.displayMedium!
                      .copyWith(
                        color: color,
                        fontWeight: FontWeight.w900,
                        height: 1.05,
                        letterSpacing: -1,
                      )
                      .sign,
                ),
                if (result.escaped) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Grade ${result.grade}',
                    style: text.headlineMedium!
                        .copyWith(
                          color: Sign.yellow,
                          fontWeight: FontWeight.w800,
                        )
                        .sign,
                  ),
                ],
                const SizedBox(height: 32),
                for (final MapEntry(:key, :value) in facts.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 190,
                          child: Text(
                            key,
                            style: text.titleLarge!.copyWith(color: color),
                          ),
                        ),
                        Text(
                          value,
                          style: text.titleLarge!
                              .copyWith(
                                color: color,
                                fontWeight: FontWeight.w800,
                                fontFeatures: steadyDigits,
                              )
                              .sign,
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 32),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    FilledButton(
                      style: result.escaped
                          ? FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Sign.green,
                            )
                          : null,
                      onPressed: onAgain,
                      child: const Text('Play again'),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: color),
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
    );
  }
}
