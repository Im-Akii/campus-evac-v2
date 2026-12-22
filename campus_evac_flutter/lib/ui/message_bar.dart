import 'package:campus_evac_client/campus_evac_client.dart';

import 'material.dart';
import 'theme.dart';

/// The latest news from the server, shown the same way to both players.
class MessageBar extends StatelessWidget {
  const MessageBar({super.key, required this.view});

  final GameView view;

  @override
  Widget build(BuildContext context) {
    final message = view.message;
    if (message == null) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        color: view.messageGood ? Sign.green : Sign.red,
        child: Text(
          message,
          style: Theme.of(context).textTheme.bodyLarge!
              .copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                height: 1.35,
              )
              .sign,
        ),
      ),
    );
  }
}
