import 'dart:async';
import 'dart:math';

import '../generated/protocol.dart';
import 'game_room.dart';

/// Every live game on this server.
///
/// Rooms are kept in memory, so both players must reach the same server. Run
/// one instance, which is plenty for this game.
class RoomManager {
  RoomManager({Random? random}) : _random = random ?? Random.secure();

  static final RoomManager instance = RoomManager();

  static const _tick = Duration(milliseconds: 200);
  static const _emptyRoomLife = Duration(minutes: 2);
  static const _maxRooms = 300;

  /// The app speaks about once a second while it is open. A player who has
  /// been silent for this many ticks, or 5 seconds, has lost the network, even
  /// if the connection still looks open from here.
  static const _silentTicks = 25;

  /// No letters that look like each other or like digits.
  static const _codeLetters = 'ABCDEFGHJKMNPQRSTUVWXYZ';

  final Random _random;
  final Map<String, _LiveRoom> _byCode = {};
  final Map<String, _LiveRoom> _byToken = {};
  Timer? _timer;

  int get roomCount => _byCode.length;

  SeatTicket create(PlayerRole role) {
    if (_byCode.length >= _maxRooms) {
      throw GameException(message: 'The server is full. Try again soon.');
    }
    String code;
    do {
      code = [
        for (var i = 0; i < 4; i++)
          _codeLetters[_random.nextInt(_codeLetters.length)],
      ].join();
    } while (_byCode.containsKey(code));
    final live = _LiveRoom(GameRoom(code, _random));
    _byCode[code] = live;
    _timer ??= Timer.periodic(_tick, (_) => tick());
    return _seat(live, role);
  }

  SeatTicket join(String code) {
    final live = _byCode[code.trim().toUpperCase()];
    if (live == null) {
      throw GameException(message: 'No room has that code.');
    }
    return _seat(live, PlayerRole.warden);
  }

  SeatTicket _seat(_LiveRoom live, PlayerRole preferred) {
    final token = [
      for (var i = 0; i < 16; i++)
        _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
    _byToken
      ..remove(live.room.addSeat(token, preferred: preferred))
      ..[token] = live;
    live.emptySince = DateTime.now();
    return SeatTicket(code: live.room.code, token: token);
  }

  /// Opens a player's view of the game. A second connection with the same
  /// token replaces the first, which is what a page reload looks like.
  StreamController<GameView> connect(String token) {
    final live = _byToken[token];
    if (live == null) {
      throw GameException(message: 'That game has ended.');
    }
    final replaced = live.connections[token];
    if (replaced != null) {
      replaced.addError(
        GameException(message: 'This seat was opened in another tab.'),
      );
      unawaited(replaced.close());
    }
    final controller = StreamController<GameView>();
    live.connections[token] = controller;
    live.silence[token] = 0;
    live.room.connect(token);
    _send(live);
    return controller;
  }

  void disconnect(String token, StreamController<GameView> controller) {
    final live = _byToken[token];
    if (live == null || live.connections[token] != controller) return;
    live.connections.remove(token);
    live.room.disconnect(token);
    live.emptySince = DateTime.now();
    unawaited(controller.close());
    _send(live);
  }

  void handle(String token, PlayerInput input) {
    final live = _byToken[token];
    if (live == null) return;
    live.silence[token] = 0;
    final changed = live.room.handle(token, input);
    // Movement is frequent and goes out with the next tick.
    if (changed && input.type != InputType.move) _send(live);
  }

  /// Moves every game forward. The timer calls this five times a second.
  void tick() {
    final now = DateTime.now();
    for (final live in _byCode.values.toList()) {
      _dropSilent(live);
      final seconds = live.clock.elapsedMicroseconds / 1e6;
      live.clock.reset();
      live.room.tick(seconds);
      if (live.room.isEmpty) {
        if (now.difference(live.emptySince) > _emptyRoomLife) _remove(live);
      } else {
        _send(live);
      }
    }
    if (_byCode.isEmpty) {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _dropSilent(_LiveRoom live) {
    for (final MapEntry(key: token, value: controller)
        in live.connections.entries.toList()) {
      final silence = live.silence[token]! + 1;
      live.silence[token] = silence;
      if (silence > _silentTicks) disconnect(token, controller);
    }
  }

  void _send(_LiveRoom live) {
    for (final MapEntry(key: token, value: controller)
        in live.connections.entries) {
      if (!controller.isClosed) controller.add(live.room.viewFor(token));
    }
  }

  void _remove(_LiveRoom live) {
    _byCode.remove(live.room.code);
    _byToken.removeWhere((_, room) => room == live);
  }
}

class _LiveRoom {
  _LiveRoom(this.room);
  final GameRoom room;
  final Map<String, StreamController<GameView>> connections = {};

  /// Ticks since each player was last heard.
  final Map<String, int> silence = {};
  final Stopwatch clock = Stopwatch()..start();
  DateTime emptySince = DateTime.now();
}
