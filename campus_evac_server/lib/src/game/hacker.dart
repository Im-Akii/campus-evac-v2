import 'dart:math';

/// Seconds between the evacuee's choice and the message about it.
const double _messageDelay = 2;

/// The hacker of the last level, who sends the warden one message that claims
/// to come from the evacuee.
///
/// It names any target except the one the evacuee chose, right or wrong, so it
/// gives nothing away.
class Hacker {
  Hacker(this._random, {required int incidents})
    : _from = _random.nextInt(incidents);

  final Random _random;

  /// The first incident, counted from 0, in which the message can come.
  final int _from;
  bool _isDone = false;
  String? _next;
  double _in = 0;

  /// What the message says that the evacuee chose now, while it is there.
  String? message;

  /// The evacuee acted on [chosen] in this incident.
  void evacueeChose(String chosen, List<String> targets, {required int at}) {
    forget();
    if (_isDone || at < _from) return;
    final others = [
      for (final target in targets)
        if (target != chosen) target,
    ];
    if (others.isEmpty) return;
    _next = others[_random.nextInt(others.length)];
    _in = _messageDelay;
  }

  void tick(double seconds) {
    if (_next == null) return;
    _in -= seconds;
    if (_in > 0) return;
    message = _next;
    _next = null;
    _isDone = true;
  }

  /// Nobody waits for an answer any more.
  void forget() {
    message = null;
    _next = null;
  }
}
