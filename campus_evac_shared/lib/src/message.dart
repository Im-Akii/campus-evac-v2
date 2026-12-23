/// The most characters in one message between the players.
const int maxMessageLength = 160;

final RegExp _gaps = RegExp(r'[\s\u0000-\u001f\u007f-\u009f\u2028\u2029]+');

/// [words] as one line without extra spaces, and no longer than a message may
/// be. Empty if there is nothing in it to send.
String tidyMessage(String words) {
  // Cut early, so that nobody can keep the server busy with a huge text.
  final start = words.length > maxMessageLength * 4
      ? words.substring(0, maxMessageLength * 4)
      : words;
  final line = start.replaceAll(_gaps, ' ').trim();
  if (line.length <= maxMessageLength) return line;
  // Whole characters only: an emoji takes more than one unit.
  final kept = StringBuffer();
  for (final rune in line.runes) {
    final next = String.fromCharCode(rune);
    if (kept.length + next.length > maxMessageLength) break;
    kept.write(next);
  }
  return kept.toString().trimRight();
}
