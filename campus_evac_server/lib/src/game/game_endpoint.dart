import 'dart:async';

import 'package:serverpod/serverpod.dart';

import '../generated/protocol.dart';
import 'room_manager.dart';

/// Everything the app can ask the server to do.
class GameEndpoint extends Endpoint {
  /// Opens a room and takes a seat in it.
  Future<SeatTicket> createRoom(Session session, PlayerRole role) async =>
      RoomManager.instance.create(role);

  /// Takes the free seat in a room.
  Future<SeatTicket> joinRoom(Session session, String code) async =>
      RoomManager.instance.join(code);

  /// The live connection for one seat: actions go in, that player's own view
  /// of the game comes out. Holding it open is what keeps the seat connected.
  Stream<GameView> play(
    Session session,
    String token,
    Stream<PlayerInput> inputs,
  ) async* {
    final rooms = RoomManager.instance;
    final connection = rooms.connect(token);
    final actions = inputs.listen(
      (input) => rooms.handle(token, input),
      onError: (_) {},
    );
    try {
      yield* connection.stream;
    } finally {
      rooms.disconnect(token, connection);
      await actions.cancel();
    }
  }
}
