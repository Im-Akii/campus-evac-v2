import 'dart:async';

import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:flutter/foundation.dart';

/// One player's live link to the server. It keeps the latest [view] and
/// reconnects by itself when the network drops.
class GameConnection extends ChangeNotifier {
  GameConnection(this._client, this.ticket) {
    _open();
  }

  final Client _client;
  final SeatTicket ticket;

  static const _retryEvery = Duration(milliseconds: 700);

  /// A little longer than the server holds a seat for.
  static const _giveUpAfter = Duration(seconds: 13);

  GameView? view;

  /// False while the link is down and being retried.
  bool online = false;

  /// Set once the game cannot be rejoined.
  String? ended;

  StreamController<PlayerInput>? _outgoing;
  StreamSubscription<GameView>? _incoming;
  Timer? _retry;
  DateTime? _downSince;
  bool _disposed = false;

  void _open() {
    final outgoing = StreamController<PlayerInput>();
    _outgoing = outgoing;
    _incoming = _client.game
        .play(ticket.token, outgoing.stream)
        .listen(
          (next) {
            view = next;
            online = true;
            _downSince = null;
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
    _incoming = null;
    _outgoing = null;
  }

  void send(PlayerInput input) {
    if (online) _outgoing?.add(input);
  }

  void act(InputType type) => send(PlayerInput(type: type));

  void answer(String optionId) =>
      send(PlayerInput(type: InputType.answer, optionId: optionId));

  @override
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    _close();
    super.dispose();
  }
}
