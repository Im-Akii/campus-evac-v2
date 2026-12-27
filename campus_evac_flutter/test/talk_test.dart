import 'package:campus_evac/game/talk.dart';
import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter_test/flutter_test.dart';

import 'views.dart';

void main() {
  group('one press says', () {
    test('what the evacuee reads on a screen', () {
      final words = thingsToSay(
        gameView(
          evacuee: EvacueePanel(
            emails: [
              EmailClue(
                id: 'Email 1',
                senderName: 'IT',
                subject: 'Hurry',
                button: 'Sign in',
                link: 'campus-web.test',
              ),
            ],
          ),
        ),
      );
      expect(words, contains('Email 1 leads to campus-web.test'));
    });

    test('what the evacuee chose, once they did', () {
      final words = thingsToSay(
        gameView(
          step: MissionStep.authorize,
          evacuee: EvacueePanel(chosen: 'PC-02'),
        ),
      );
      expect(words.first, 'I chose PC-02. Please confirm it');
    });

    test('what the warden has on record', () {
      final words = thingsToSay(
        gameView(
          role: PlayerRole.warden,
          mission: RoomId.cafeteria,
          marks: ['People board'],
          warden: WardenPanel(
            targets: ['R. Menon'],
            signIns: [SignIn(person: 'R. Menon', place: 'Workshop')],
          ),
        ),
      );
      expect(words, contains('R. Menon is signed in from the Workshop'));
      expect(words, contains('Go to People board'));
    });

    test('nothing that a message has no space for', () {
      final words = [
        ...thingsToSay(gameView(phase: GamePhase.lobby)),
        ...thingsToSay(gameView(evacuee: EvacueePanel())),
      ];
      expect(words, isNotEmpty);
      for (final phrase in words) {
        expect(tidyMessage(phrase), phrase);
      }
    });
  });
}
