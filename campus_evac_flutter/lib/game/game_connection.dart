import 'dart:async';
import 'dart:math' as math;

import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:flutter/foundation.dart';

/// One player's live link to the server. It keeps the latest [view] and
/// reconnects by itself when the network drops.
class GameConnection extends ChangeNotifier {
  GameConnection(this._newClient, this.ticket) {
    _open();
    _watch = Timer.periodic(const Duration(seconds: 1), (_) {
      if (online && ++_silence >= _silenceLimit) _dropped();
    });
  }

  final Client Function() _newClient;
  final SeatTicket ticket;

  /// The server speaks five times a second. After this many seconds without a
  /// word the link is dead, even if the browser has not noticed.
  static const _silenceLimit = 5;

  /// The player answers every few messages, so the server knows they are still
  /// there. A timer would not do for that: browsers slow the timers down in a
  /// tab that nobody is looking at.
  static const _answerEvery = 5;

  static const _retryEvery = Duration(milliseconds: 700);

  /// A little longer than the server holds a seat for.
  static const _giveUpAfter = Duration(seconds: 13);

  GameView? view;

  /// False while the link is down and being retried.
  bool online = false;

  /// Set once the game cannot be rejoined.
  String? ended;

  Client? _client;
  StreamController<PlayerInput>? _outgoing;
  StreamSubscription<GameView>? _incoming;
  late final Timer _watch;
  int _silence = 0;
  int _unanswered = 0;
  Timer? _retry;
  DateTime? _downSince;
  bool _disposed = false;
  int _lastAction = 0;

  /// Every try gets a client of its own, so it never waits for a dead link.
  void _open() {
    final client = _client = _newClient();
    final outgoing = _outgoing = StreamController<PlayerInput>();
    _incoming = client.game
        .play(ticket.token, outgoing.stream)
        .listen(
          (next) {
            view = next;
            online = true;
            _silence = 0;
            _downSince = null;
            if (++_unanswered >= _answerEvery) {
              send(PlayerInput(type: InputType.here));
            }
            notifyListeners();
          },
          onError: (Object error) {
            if (error is GameException) {
              _end(error.message);
            } else {
              _dropped();
            }
          },
          onDone: _dropped,
        );
  }

  void _dropped() {
    if (_disposed || ended != null || (_retry?.isActive ?? false)) return;
    online = false;
    final downSince = _downSince ??= DateTime.now();
    if (DateTime.now().difference(downSince) > _giveUpAfter) {
      _end('The connection to the server was lost.');
      return;
    }
    _close();
    _retry = Timer(_retryEvery, () {
      if (!_disposed) _open();
    });
    notifyListeners();
  }

  void _end(String reason) {
    if (_disposed || ended != null) return;
    ended = reason;
    online = false;
    _close();
    notifyListeners();
  }

  void _close() {
    unawaited(_incoming?.cancel());
    unawaited(_outgoing?.close());
    _client?.close();
    _incoming = null;
    _outgoing = null;
    _client = null;
  }

  void send(PlayerInput input) {
    if (!online) return;
    _unanswered = 0;
    _outgoing?.add(input);
  }

  /// Does something in the game, on [target] if it needs one.
  ///
  /// Actions are numbered, so the server can tell a new one from a repeat.
  /// After reloading the page the numbers go on from where they were.
  void act(InputType type, [String? target]) {
    _lastAction = math.max(_lastAction, view?.lastAction ?? 0) + 1;
    send(PlayerInput(type: type, target: target, action: _lastAction));
  }

  @override
  void dispose() {
    _disposed = true;
    _watch.cancel();
    _retry?.cancel();
    _close();
    super.dispose();
  }
}
