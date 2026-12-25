import 'dart:math';

import '../generated/protocol.dart';

/// Whose account the hacker stole. Every solved puzzle clears one of the
/// suspects, but only for one of the two players.
class Theft {
  Theft(Random random) {
    final people = ([..._people]..shuffle(random)).take(4).toList();
    thief = people[random.nextInt(people.length)];
    suspects = [...people]..sort();
    final others = [
      for (final person in people)
        if (person != thief) person,
    ];
    // Two for one player and one for the other, in any order.
    final roles = [
      ...PlayerRole.values,
      PlayerRole.values[random.nextInt(PlayerRole.values.length)],
    ]..shuffle(random);
    _cleared = [
      for (final (i, person) in others.indexed)
        (person: person, role: roles[i]),
    ];
  }

  static const _people = [
    'B. Archer',
    'D. Finch',
    'F. Greene',
    'H. Marsh',
    'J. Norton',
    'L. Pike',
    'N. Quill',
    'S. Rowe',
  ];

  late final List<String> suspects;

  /// Whose account it was. It must never reach a player.
  late final String thief;
  late final List<({String person, PlayerRole role})> _cleared;

  /// Whom the puzzle solved after [solved] others clears, and for whom. Null
  /// when there is nobody left to clear.
  ({String person, PlayerRole role})? clearedBy(int solved) =>
      _cleared.elementAtOrNull(solved);

  /// Everybody that the first [solved] puzzles cleared for one player.
  List<String> clearedFor(PlayerRole role, int solved) => [
    for (final entry in _cleared.take(solved))
      if (entry.role == role) entry.person,
  ];
}
