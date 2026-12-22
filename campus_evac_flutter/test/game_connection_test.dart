import 'dart:async';

import 'package:campus_evac/game/game_connection.dart';
import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter_test/flutter_test.dart';

import 'views.dart';

/// A server that speaks only when the test says so.
class FakeServer extends Fake implements Client, EndpointGame {
  final views = StreamController<GameView>();
  final heard = <PlayerInput>[];
  bool closed = false;

  @override
  EndpointGame get game => this;

  @override
  Stream<GameView> play(String token, Stream<PlayerInput> inputs) {
    inputs.listen(heard.add);
    return views.stream;
  }

  @override
  void close() => closed = true;
}

void main() {
  late List<FakeServer> links;
  late GameConnection seat;

  setUp(() => links = []);

  GameConnection open() => seat = GameConnection(() {
    links.add(FakeServer());
    return links.last;
  }, SeatTicket(code: 'TEST', token: 'token'));

  /// The server sends [views] of the game, five every second.
  Future<void> play(WidgetTester tester, {required int views}) async {
    for (var i = 0; i < views; i++) {
      links.last.views.add(gameView(mission: RoomId.library));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  testWidgets('a player who does nothing still answers', (tester) async {
    open();
    await play(tester, views: 25);
    expect(seat.online, isTrue);
    expect(links.single.heard.map((input) => input.type), [
      for (var i = 0; i < 5; i++) InputType.here,
    ]);
    seat.dispose();
  });

  testWidgets('a player who acts has nothing to add', (tester) async {
    open();
    for (var i = 0; i < 10; i++) {
      await play(tester, views: 2);
      seat.act(InputType.askHint);
    }
    await tester.pump();
    expect(links.single.heard.map((input) => input.type), [
      for (var i = 0; i < 10; i++) InputType.askHint,
    ]);
    seat.dispose();
  });

  testWidgets('a silent server gets a new connection', (tester) async {
    open();
    await play(tester, views: 5);
    await tester.pump(const Duration(seconds: 3));
    expect(seat.online, isTrue);
    expect(links, hasLength(1));

    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(seat.online, isFalse);
    expect(links, hasLength(2));
    expect(links.first.closed, isTrue);

    await play(tester, views: 1);
    expect(seat.online, isTrue);
    expect(seat.ended, isNull);
    seat.dispose();
  });

  testWidgets('a refused seat is not tried again', (tester) async {
    open();
    await play(tester, views: 1);
    links.single.views.addError(GameException(message: 'That game has ended.'));
    await tester.pump(const Duration(seconds: 3));
    expect(seat.ended, 'That game has ended.');
    expect(links, hasLength(1));
    seat.dispose();
  });
}
