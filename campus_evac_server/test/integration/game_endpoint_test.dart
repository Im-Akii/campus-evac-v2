import 'dart:async';

import 'package:campus_evac_server/src/generated/protocol.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given the game endpoint', (sessionBuilder, endpoints) {
    test('two players can meet by room code and start a game', () async {
      final host = await endpoints.game.createRoom(
        sessionBuilder,
        PlayerRole.evacuee,
      );
      final guest = await endpoints.game.joinRoom(
        sessionBuilder,
        host.code.toLowerCase(),
      );
      expect(guest.code, host.code);
      expect(guest.token, isNot(host.token));

      final hostInput = StreamController<PlayerInput>();
      final guestInput = StreamController<PlayerInput>();
      final hostViews = StreamIterator(
        endpoints.game.play(sessionBuilder, host.token, hostInput.stream),
      );
      final guestViews = StreamIterator(
        endpoints.game.play(sessionBuilder, guest.token, guestInput.stream),
      );

      Future<GameView> until(
        StreamIterator<GameView> views,
        bool Function(GameView) test,
      ) async {
        while (await views.moveNext()) {
          if (test(views.current)) return views.current;
        }
        fail('The stream ended early');
      }

      await until(guestViews, (view) => view.partnerConnected);
      await until(hostViews, (view) => view.partnerConnected);
      hostInput.add(PlayerInput(type: InputType.start, action: 1));

      final evacuee = await until(
        hostViews,
        (view) => view.phase == GamePhase.playing,
      );
      final warden = await until(
        guestViews,
        (view) => view.phase == GamePhase.playing,
      );
      expect(evacuee.role, PlayerRole.evacuee);
      expect(evacuee.warden, isNull);
      expect(warden.role, PlayerRole.warden);
      expect(warden.evacuee, isNull);
      expect(warden.warden!.cards, isNotEmpty);

      // The warden's mark reaches the evacuee.
      guestInput.add(
        PlayerInput(type: InputType.mark, target: 'Access card', action: 1),
      );
      final marked = await until(hostViews, (view) => view.marks.isNotEmpty);
      expect(marked.marks, ['Access card']);
      expect(marked.warden, isNull);

      await guestViews.cancel();
      await until(hostViews, (view) => view.phase == GamePhase.paused);
      await hostViews.cancel();
      await hostInput.close();
      await guestInput.close();
    });

    test('an unknown code is refused', () async {
      await expectLater(
        endpoints.game.joinRoom(sessionBuilder, '0000'),
        throwsA(isA<GameException>()),
      );
    });
  });
}
