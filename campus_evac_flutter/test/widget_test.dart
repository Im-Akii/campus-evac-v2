import 'package:campus_evac/screens/puzzle_panel.dart';
import 'package:campus_evac/screens/warden_desk.dart';
import 'package:campus_evac/ui/material.dart';
import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:flutter_test/flutter_test.dart';

GameView wardenView(WardenPanel panel) => GameView(
  code: 'TEST',
  role: PlayerRole.warden,
  phase: GamePhase.playing,
  partnerJoined: true,
  partnerConnected: true,
  secondsLeft: 300,
  air: 90,
  openDoors: ['foyerLibrary'],
  evacueeX: 0,
  evacueeZ: 0,
  evacueeYaw: 0,
  correctionId: 1,
  puzzleRoom: 'library',
  puzzlesSolved: 0,
  wrongAnswers: 0,
  messageId: 0,
  messageGood: true,
  warden: panel,
);

void main() {
  testWidgets('the warden sees the staff domains', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WardenDesk(
            view: wardenView(
              WardenPanel(
                smokeByRoom: {'foyer': 0.5},
                staffDomains: ['mail.northfield.example'],
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('mail.northfield.example'), findsOneWidget);
    expect(find.text('5:00'), findsOneWidget);
    expect(find.text('Evacuee is in: Library'), findsOneWidget);
  });

  testWidgets('the evacuee must pick an option before answering', (
    tester,
  ) async {
    final answers = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PuzzlePanel(
            panel: EvacueePanel(
              smokeHere: 0,
              atTerminal: true,
              computers: [
                ComputerClue(
                  id: 'pc-1',
                  label: 'PC 1',
                  address: '10.20.11.4',
                  screen: 'Locked. Nobody signed in.',
                ),
              ],
            ),
            onAnswer: answers.add,
            onClose: () {},
          ),
        ),
      ),
    );
    await tester.tap(find.text('Isolate this computer'));
    expect(answers, isEmpty);
    await tester.tap(find.text('PC 1'));
    await tester.pump();
    await tester.tap(find.text('Isolate this computer'));
    expect(answers, ['pc-1']);
  });
}
