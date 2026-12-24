import 'dart:math' as math;

import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';

import '../game/sound.dart';
import '../game/talk.dart';
import 'material.dart';
import 'panels.dart';
import 'phone_size.dart';
import 'theme.dart';
import 'touch.dart';

/// What this player calls the other one.
String partnerOf(GameView view) =>
    view.role == PlayerRole.evacuee ? 'warden' : 'evacuee';

/// Puts the messages where they cover the least: on a phone at the bottom, and
/// in a wide window beside what the player is reading.
class TalkLayer extends StatelessWidget {
  const TalkLayer(this.talk, {super.key, this.lift = 0});

  final Talk talk;

  /// The height of the buttons at the bottom that should stay in reach.
  final double lift;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: talk,
    builder: (context, _) {
      final view = talk.view;
      if (!talk.isOpen || view == null) return const SizedBox.shrink();
      final size = MediaQuery.sizeOf(context);
      final keyboard = MediaQuery.viewInsetsOf(context).bottom;
      final sheet = size.width < 600;
      // A phone on its side has no height to spare for that.
      final below = math.max(keyboard, isLow(size) ? 0.0 : lift);
      final free = size.height - below;
      return Padding(
        padding: EdgeInsets.only(bottom: below),
        child: SafeArea(
          minimum: EdgeInsets.all(sheet ? 8 : 16),
          child: Align(
            // The warden's records are on the right in a wide window and on the
            // left in a narrow one. The evacuee acts in the middle.
            alignment: sheet
                ? Alignment.bottomCenter
                : view.role == PlayerRole.warden &&
                      size.width >= 900 &&
                      !isLow(size)
                ? Alignment.bottomLeft
                : Alignment.bottomRight,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: sheet
                    ? double.infinity
                    : ((size.width - 700) / 2 - 24).clamp(300, 400),
                maxHeight: sheet && keyboard == 0
                    ? free * 0.62
                    : math.min(free - 16, 540),
              ),
              child: TalkPanel(talk: talk, view: view, roomy: free > 330),
            ),
          ),
        ),
      );
    },
  );
}

/// The conversation, things to say with one press, and a line to type.
class TalkPanel extends StatefulWidget {
  const TalkPanel({
    super.key,
    required this.talk,
    required this.view,
    this.roomy = true,
  });

  final Talk talk;
  final GameView view;

  /// False when a phone's keyboard leaves space for little more than a line.
  final bool roomy;

  @override
  State<TalkPanel> createState() => _TalkPanelState();
}

class _TalkPanelState extends State<TalkPanel> {
  final _words = TextEditingController();

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  void _say(String words) {
    playCue(Cue.press);
    widget.talk.say(words);
  }

  /// Back to the game at once: T, a few words, Enter.
  void _sendTyped() {
    if (_words.text.trim().isNotEmpty) _say(_words.text);
    _words.clear();
    widget.talk.close();
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final partner = partnerOf(view);
    final messages = view.messages;
    final said = {
      for (final message in messages)
        if (message.mine) message.text,
    };
    return Material(
      color: Sign.panel,
      elevation: 8,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Sign.bright, width: 1.5),
      ),
      // A press on one of the phrases leaves the keyboard with the text field.
      child: TextFieldTapRegion(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
              child: Row(
                children: [
                  const Icon(Icons.chat_outlined, color: Sign.bright, size: 21),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Tell your $partner', style: strong(18)),
                  ),
                  IconButton(
                    onPressed: widget.talk.close,
                    tooltip: 'Close messages',
                    icon: const Icon(Icons.close, color: Sign.text),
                  ),
                ],
              ),
            ),
            if (widget.roomy) ...[
              Flexible(
                child: messages.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: Text(
                          'The game cannot hear you. What you send here shows '
                          'up on your $partner\'s screen.',
                          style: plain(15, Sign.muted),
                        ),
                      )
                    : ListView(
                        // The newest one is always in sight.
                        reverse: true,
                        shrinkWrap: true,
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                        children: [
                          for (final message in messages.reversed)
                            _Said(message),
                        ],
                      ),
              ),
              const Divider(height: 1, color: Sign.line),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 176),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                  child: Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      for (final words in thingsToSay(view))
                        _Phrase(
                          words,
                          said: said.contains(tidyMessage(words)),
                          onPressed: () => _say(words),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _words,
                      // On a phone the keyboard would cover the phrases.
                      autofocus: !usesTouch.value,
                      maxLength: maxMessageLength,
                      textInputAction: TextInputAction.send,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => _sendTyped(),
                      style: plain(16),
                      decoration: const InputDecoration(
                        hintText: 'Write a message',
                        counterText: '',
                        isDense: true,
                      ),
                    ),
                  ),
                  IconButton.filled(
                    onPressed: _sendTyped,
                    tooltip: 'Send',
                    style: IconButton.styleFrom(
                      backgroundColor: Sign.green,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(48, 48),
                    ),
                    icon: const Icon(Icons.send, size: 21),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Said extends StatelessWidget {
  const _Said(this.message);
  final ChatMessage message;

  @override
  Widget build(BuildContext context) => Align(
    alignment: message.mine ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      margin: EdgeInsets.fromLTRB(
        message.mine ? 36 : 0,
        0,
        message.mine ? 0 : 36,
        6,
      ),
      padding: const EdgeInsets.fromLTRB(11, 8, 11, 6),
      decoration: BoxDecoration(
        color: message.mine ? Sign.green : Sign.night,
        border: Border.all(color: message.mine ? Sign.green : Sign.line),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        message.text,
        style: plain(16, message.mine ? Colors.white : Sign.text),
      ),
    ),
  );
}

class _Phrase extends StatelessWidget {
  const _Phrase(this.words, {required this.said, required this.onPressed});

  final String words;

  /// Whether it went out already. It can be said again.
  final bool said;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      foregroundColor: said ? Sign.muted : Sign.pale,
      side: BorderSide(color: said ? Sign.line : Sign.green),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      minimumSize: const Size(44, 42),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: strong(14.5),
    ),
    child: Text(words),
  );
}

/// What the partner just said, on top of whatever this player is doing.
class PartnerSays extends StatelessWidget {
  const PartnerSays(this.talk, {super.key});

  final Talk talk;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: talk,
    builder: (context, _) {
      final news = talk.isOpen ? null : talk.news;
      final view = talk.view;
      return Passing(
        id: news?.id,
        child: news == null || view == null
            ? null
            : Semantics(
                liveRegion: true,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 460),
                  padding: const EdgeInsets.fromLTRB(14, 11, 16, 9),
                  decoration: BoxDecoration(
                    color: Sign.pale,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [
                      const Icon(Icons.chat, color: Sign.ink, size: 20),
                      Flexible(
                        child: Text.rich(
                          TextSpan(
                            text: 'Your ${partnerOf(view)}: ',
                            style: plain(16, Sign.faded),
                            children: [
                              TextSpan(
                                text: news.text,
                                style: strong(16, Sign.ink),
                              ),
                            ],
                          ),
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      );
    },
  );
}
