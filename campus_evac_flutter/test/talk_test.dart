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
                id: 'Message 1',
                senderName: 'IT',
                senderAddress: 'it@campus.test',
                subject: 'Hi',
                preview: 'Hello.',
              ),
            ],
          ),
        ),
      );
      expect(words, contains('Message 1 is from it@campus.test'));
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
          marks: ['Campus directory'],
          warden: WardenPanel(
            targets: ['B-204'],
            sightings: [
              for (final (place, second) in [
                ('Library', 100),
                ('Gallery', 120),
              ])
                BadgeSighting(
                  badge: 'B-204',
                  place: place,
                  time: '14:05',
                  second: second,
                ),
            ],
          ),
        ),
      );
      expect(words, contains('B-204: Library to Gallery in 20 s'));
      expect(words, contains('Go to Campus directory'));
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
