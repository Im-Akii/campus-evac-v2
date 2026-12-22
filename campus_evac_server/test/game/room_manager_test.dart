import 'dart:math';

import 'package:campus_evac_server/src/game/room_manager.dart';
import 'package:campus_evac_server/src/generated/protocol.dart';
import 'package:test/test.dart';

void main() {
  late RoomManager rooms;
  late DateTime time;
  late String evacuee;
  late String warden;
  late List<GameView> wardenViews;

  /// Lets [ticks] fifths of a second pass, with these players still there.
  void pass(int ticks, {required List<String> present}) {
    for (var i = 0; i < ticks; i++) {
      for (final token in present) {
        rooms.handle(token, PlayerInput(type: InputType.here));
      }
      rooms.tick();
    }
  }

  /// Opens a connection for [token]. It ends with an error when another one
  /// takes its place.
  void connect(String token) => rooms
      .connect(token)
      .stream
      .listen(
        token == warden ? wardenViews.add : (_) {},
        onError: (_) {},
      );

  setUp(() {
    time = DateTime(2027);
    rooms = RoomManager(random: Random(1), now: () => time);
    final host = rooms.create(PlayerRole.evacuee);
    evacuee = host.token;
    warden = rooms.join(host.code).token;
    wardenViews = [];
    connect(evacuee);
    connect(warden);
    rooms.handle(evacuee, PlayerInput(type: InputType.start, action: 1));
  });

  test('a player who only watches keeps the seat', () async {
    pass(100, present: [evacuee, warden]);
    await pumpEventQueue();
    expect(wardenViews.last.phase, GamePhase.playing);
  });

  test('a player who goes silent is let go, and can come back', () async {
    pass(24, present: [warden]);
    await pumpEventQueue();
    expect(wardenViews.last.phase, GamePhase.playing);

    pass(2, present: [warden]);
    await pumpEventQueue();
    expect(wardenViews.last.phase, GamePhase.paused);
    expect(wardenViews.last.partnerConnected, isFalse);

    connect(evacuee);
    pass(1, present: [evacuee, warden]);
    await pumpEventQueue();
    expect(wardenViews.last.phase, GamePhase.playing);
  });

  test('coming back before that does not stop the game', () async {
    pass(20, present: [warden]);
    connect(evacuee);
    pass(20, present: [warden]);
    await pumpEventQueue();
    expect(wardenViews.map((view) => view.phase).toSet(), {
      GamePhase.lobby,
      GamePhase.playing,
    });
  });

  test('a friend who left the lobby can join again with the code', () async {
    final host = rooms.create(PlayerRole.warden);
    final friend = rooms.join(host.code);
    rooms.connect(host.token).stream.listen((_) {});
    final connection = rooms.connect(friend.token)..stream.listen((_) {});
    expect(() => rooms.join(host.code), throwsA(isA<GameException>()));

    rooms.disconnect(friend.token, connection);
    final views = <GameView>[];
    final again = rooms.join(host.code);
    rooms.connect(again.token).stream.listen(views.add);
    await pumpEventQueue();
    expect(views.last.role, PlayerRole.evacuee);
    expect(views.last.partnerConnected, isTrue);
    expect(() => rooms.connect(friend.token), throwsA(isA<GameException>()));
  });

  test('a room that nobody uses closes after an hour', () async {
    final problems = <Object>[];
    final host = rooms.create(PlayerRole.warden);
    rooms.connect(host.token).stream.listen((_) {}, onError: problems.add);

    time = time.add(const Duration(minutes: 59));
    pass(1, present: [host.token]);
    rooms.handle(host.token, PlayerInput(type: InputType.swapRoles, action: 1));
    time = time.add(const Duration(minutes: 59));
    pass(1, present: [host.token]);
    await pumpEventQueue();
    expect(problems, isEmpty);

    time = time.add(const Duration(minutes: 2));
    pass(1, present: [host.token]);
    await pumpEventQueue();
    expect(problems.single, isA<GameException>());
    expect(() => rooms.join(host.code), throwsA(isA<GameException>()));
  });

  test('a room that everybody left closes after two minutes', () {
    final host = rooms.create(PlayerRole.warden);
    time = time.add(const Duration(minutes: 1));
    pass(1, present: [evacuee, warden]);
    expect(rooms.roomCount, 2);
    time = time.add(const Duration(minutes: 2));
    pass(1, present: [evacuee, warden]);
    expect(rooms.roomCount, 1);
    expect(() => rooms.connect(host.token), throwsA(isA<GameException>()));
  });

  test('a ticket for an unknown game is refused', () {
    expect(() => rooms.connect('nobody'), throwsA(isA<GameException>()));
    expect(() => rooms.join('0000'), throwsA(isA<GameException>()));
  });
}
