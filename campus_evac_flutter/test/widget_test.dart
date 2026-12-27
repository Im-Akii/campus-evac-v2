import 'package:campus_evac/game/game_connection.dart';
import 'package:campus_evac/game/talk.dart';
import 'package:campus_evac/screens/evacuee_hud.dart';
import 'package:campus_evac/screens/evidence.dart';
import 'package:campus_evac/screens/lobby_view.dart';
import 'package:campus_evac/screens/result_view.dart';
import 'package:campus_evac/screens/terminal.dart';
import 'package:campus_evac/ui/blackout_panel.dart';
import 'package:campus_evac/ui/floor_plan.dart';
import 'package:campus_evac/ui/material.dart';
import 'package:campus_evac/ui/panels.dart';
import 'package:campus_evac/ui/phone_size.dart';
import 'package:campus_evac/ui/seat_controls.dart';
import 'package:campus_evac/ui/talk_panel.dart';
import 'package:campus_evac/ui/touch.dart';
import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_server.dart';
import 'views.dart';

EmailClue email(int number) => EmailClue(
  id: 'Email $number',
  senderName: 'Student Records',
  subject: 'Last reminder $number: a signature is missing',
  button: 'Check my bank details',
  link: 'westhaven-service$number.test',
);

void main() {
  setUpAll(loadLetters);

  group('the evacuee\'s screens', () {
    Future<List<String>> open(
      WidgetTester tester,
      Device device,
      EvacueePanel panel,
    ) async {
      final chosen = <String>[];
      await show(
        tester,
        Terminal(
          device: device,
          view: gameView(mission: device.room, evacuee: panel),
          onChoose: chosen.add,
          onClose: () => chosen.add('closed'),
          onSwitch: null,
        ),
      );
      return chosen;
    }

    testWidgets('mail shows where a button leads and reports one email', (
      tester,
    ) async {
      final chosen = await open(
        tester,
        deviceOf(DeviceKind.mailTerminal),
        EvacueePanel(emails: [for (var i = 1; i <= 3; i++) email(i)]),
      );
      expect(find.text('westhaven-service2.test'), findsOneWidget);
      await tester.tap(find.text('Report').at(1));
      expect(chosen, ['Email 2']);
      // The same words as on the desk, so that both know what to look for.
      expect(find.text(alertIn(RoomId.library)!), findsOneWidget);
    });

    testWidgets('all emails look the same until one is reported', (
      tester,
    ) async {
      await open(
        tester,
        deviceOf(DeviceKind.mailTerminal),
        EvacueePanel(emails: [for (var i = 1; i <= 3; i++) email(i)]),
      );
      expect(find.text('Report'), findsNWidgets(3));
      expect(find.text('Reported'), findsNothing);
    });

    testWidgets('a computer shows only its own activity', (tester) async {
      final chosen = await open(
        tester,
        deviceById('PC-02')!,
        EvacueePanel(
          computers: [
            ComputerClue(id: 'PC-01', activity: 'Idle.'),
            ComputerClue(id: 'PC-02', activity: 'Uploading a video.'),
          ],
        ),
      );
      expect(find.text('Uploading a video.'), findsOneWidget);
      expect(find.text('Idle.'), findsNothing);
      await tester.tap(find.text('Isolate PC-02'));
      expect(chosen, ['PC-02']);
    });

    testWidgets('the people board shows who is where', (tester) async {
      await open(
        tester,
        deviceOf(DeviceKind.peopleBoard),
        EvacueePanel(
          people: [
            PersonPlace(
              person: 'R. Menon',
              job: 'Catering',
              place: 'Music Room',
            ),
          ],
        ),
      );
      expect(find.text('R. Menon'), findsOneWidget);
      expect(find.text('Music Room'), findsOneWidget);
    });

    testWidgets('a password can be reset, and the screen can be closed', (
      tester,
    ) async {
      final chosen = await open(
        tester,
        deviceOf(DeviceKind.accountTerminal),
        EvacueePanel(logins: ['R. Menon']),
      );
      await tester.tap(find.text('Reset password'));
      await tester.tap(find.text('Close (E)'));
      expect(chosen, ['R. Menon', 'closed']);
    });

    testWidgets('all of them fit on a phone, with the website in one piece', (
      tester,
    ) async {
      final panel = EvacueePanel(
        chosen: 'Email 2',
        emails: [for (var i = 1; i <= 5; i++) email(i)],
        logins: ['R. Menon', 'S. Lindqvist'],
        computers: [ComputerClue(id: 'PC-01', activity: 'Idle.')],
        people: [
          for (final name in ['R. Menon', 'S. Lindqvist'])
            PersonPlace(person: name, job: 'Maintenance', place: 'Science Lab'),
        ],
      );
      for (final kind in [
        DeviceKind.mailTerminal,
        DeviceKind.computer,
        DeviceKind.peopleBoard,
        DeviceKind.accountTerminal,
      ]) {
        final device = deviceOf(kind);
        var switched = 0;
        await show(
          tester,
          Terminal(
            device: device,
            view: gameView(mission: device.room, evacuee: panel),
            onChoose: (_) {},
            onClose: () {},
            onSwitch: () => switched++,
          ),
          size: const Size(390, 844),
          touch: true,
        );
        expect(find.text('Close'), findsOneWidget);
        if (kind == DeviceKind.peopleBoard) continue;
        await tester.tap(find.text('Security desk'));
        expect(switched, 1);
      }
    });

    testWidgets('evidence that has not arrived yet does not break them', (
      tester,
    ) async {
      for (final kind in [
        DeviceKind.mailTerminal,
        DeviceKind.computer,
        DeviceKind.peopleBoard,
        DeviceKind.accountTerminal,
      ]) {
        await open(tester, deviceOf(kind), EvacueePanel());
        expect(find.text('Starting up'), findsOneWidget);
      }
    });
  });

  group('the screens upstairs', () {
    Future<List<String>> open(
      WidgetTester tester,
      DeviceKind kind,
      EvacueePanel panel,
    ) async {
      final chosen = <String>[];
      final device = deviceOf(kind);
      await show(
        tester,
        Terminal(
          device: device,
          view: gameView(
            level: Level.blackout,
            mission: device.incident,
            evacuee: panel,
          ),
          onChoose: chosen.add,
          onClose: () {},
          onSwitch: null,
        ),
        size: const Size(390, 844),
        touch: true,
      );
      return chosen;
    }

    testWidgets('fit on a phone, and choose what is pressed', (tester) async {
      var chosen = await open(
        tester,
        DeviceKind.backupRack,
        EvacueePanel(
          drives: [
            DriveClue(id: 'Drive A', made: '12:10', isComplete: true),
            DriveClue(id: 'Drive B', made: '13:25', isComplete: false),
          ],
        ),
      );
      expect(find.text('Failed'), findsOneWidget);
      await tester.tap(find.text('Restore').last);
      expect(chosen, ['Drive B']);

      chosen = await open(
        tester,
        DeviceKind.dutyBoard,
        EvacueePanel(
          duties: [
            DutyRow(
              person: 'A. Brook',
              job: 'Exams officer',
              needs: ['Exam papers', 'Room bookings', 'Timetable'],
            ),
          ],
        ),
      );
      await tester.tap(find.text('Remove rights'));
      expect(chosen, ['A. Brook']);

      chosen = await open(
        tester,
        DeviceKind.callConsole,
        EvacueePanel(
          calls: [
            CallClue(
              id: 'Caller 1',
              person: 'Deputy Head',
              phone: '418',
              text: 'Open the back door, quickly!',
            ),
          ],
        ),
      );
      expect(find.textContaining('calling from 418'), findsOneWidget);
      await tester.tap(find.text('Put through'));
      expect(chosen, ['Caller 1']);
    });
  });

  group('the last level', () {
    testWidgets('blocks a network, and names a suspect', (tester) async {
      Future<List<String>> open(DeviceKind kind, EvacueePanel panel) async {
        final chosen = <String>[];
        final device = deviceOf(kind);
        await show(
          tester,
          Terminal(
            device: device,
            view: gameView(
              level: Level.fightBack,
              mission: device.incident,
              evacuee: panel,
            ),
            onChoose: chosen.add,
            onClose: () {},
            onSwitch: null,
          ),
          size: const Size(390, 844),
          touch: true,
        );
        return chosen;
      }

      var chosen = await open(
        DeviceKind.wifiScanner,
        EvacueePanel(
          networks: [
            for (final (i, code) in ['3F-81', 'C2-07', '9A-44'].indexed)
              NetworkClue(
                id: 'Network ${i + 1}',
                name: 'Westhaven-School',
                code: code,
              ),
          ],
        ),
      );
      expect(find.text('Westhaven-School'), findsNWidgets(3));
      await tester.tap(find.text('Block').at(1));
      expect(chosen, ['Network 2']);

      chosen = await open(
        DeviceKind.gateTerminal,
        EvacueePanel(
          suspects: ['A. Brook', 'C. Dale', 'E. Fox', 'H. Marsh'],
          cleared: ['C. Dale'],
        ),
      );
      expect(find.text('Cleared by your logs'), findsOneWidget);
      expect(find.text('Your logs do not say'), findsNWidgets(3));
      await tester.tap(find.text('Lock').last);
      expect(chosen, ['H. Marsh']);
    });

    Widget decision(
      WardenPanel panel,
      ValueChanged<String> onAuthorize, {
      RoomId mission = RoomId.field,
      String? target,
    }) => Align(
      alignment: Alignment.topLeft,
      child: Decision(
        view: gameView(
          role: PlayerRole.warden,
          level: Level.fightBack,
          mission: mission,
          step: MissionStep.authorize,
          warden: panel,
        ),
        target: target,
        onPick: (_) {},
        onAuthorize: onAuthorize,
      ),
    );

    testWidgets('takes four digits for the gate, no more and no less', (
      tester,
    ) async {
      final sent = <String>[];
      await show(tester, decision(WardenPanel(targets: []), sent.add));
      await tester.enterText(find.byType(TextField), '47a1');
      await tester.pump();
      await tester.tap(find.text('Open the gate'));
      expect(sent, isEmpty);
      await tester.enterText(find.byType(TextField), '4711');
      await tester.pump();
      await tester.tap(find.text('Open the gate'));
      expect(sent, ['4711']);
      // The next try starts empty, also with Enter.
      await tester.enterText(find.byType(TextField), '0815');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      expect(sent, ['4711', '0815']);
    });

    testWidgets('shows the fake message like one from the partner', (
      tester,
    ) async {
      final panel = WardenPanel(
        targets: ['Network 1', 'Network 2'],
        fakeMessage: 'Network 2',
      );
      await show(
        tester,
        decision(panel, (_) {}, mission: RoomId.gym),
        size: const Size(390, 844),
        touch: true,
      );
      expect(find.textContaining('Partner'), findsOneWidget);
      expect(find.textContaining('it is Network 2 now'), findsOneWidget);
    });

    testWidgets('shows on the desk where each code belongs', (tester) async {
      Future<void> records(RoomId room, WardenPanel panel) => show(
        tester,
        Evidence(
          view: gameView(
            role: PlayerRole.warden,
            level: Level.fightBack,
            mission: room,
            warden: panel,
          ),
          onMark: (_) {},
        ),
        size: const Size(390, 844),
        touch: true,
      );
      await records(
        RoomId.gym,
        WardenPanel(
          targets: ['Network 1'],
          accessPoints: [
            for (final (code, place) in [
              ('3F-81', 'Gym'),
              ('C2-07', 'Computer Lab'),
              ('9A-44', 'Library'),
            ])
              AccessPoint(code: code, place: place),
          ],
        ),
      );
      for (final text in ['3F-81', 'Gym', 'Computer Lab', '9A-44']) {
        expect(find.text(text), findsOneWidget);
      }
      final names = ['A. Brook', 'C. Dale', 'E. Fox', 'H. Marsh'];
      await records(
        RoomId.gate,
        WardenPanel(
          targets: names,
          suspects: names,
          cleared: ['A. Brook', 'E. Fox'],
        ),
      );
      expect(find.text('Cleared by your logs'), findsNWidgets(2));
    });

    testWidgets('has a plan of its own for the grounds', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final size in const [Size(1366, 768), Size(390, 844)]) {
        for (final grounds in [false, true]) {
          await show(
            tester,
            Align(
              alignment: Alignment.topLeft,
              child: FloorPlan(
                level: Level.fightBack,
                grounds: grounds,
                person: (x: 0, z: 20, floor: 0, yaw: 0),
                wayOut: wayFrom(RoomId.yard, level: Level.fightBack),
                smoke: const {RoomId.library: 0.6},
                openDoors: DoorId.values.toSet(),
                focus: RoomId.gym,
                devices: grounds
                    ? [
                        for (final room in [RoomId.gym, RoomId.field])
                          ...devicesFor(room),
                      ]
                    : const [],
                onMark: (_) {},
              ),
            ),
            size: size,
          );
          expect(
            find.bySemanticsLabel(RegExp('in the Courtyard')),
            findsOneWidget,
          );
          expect(
            find.text('Wi-Fi scanner'),
            grounds ? findsOneWidget : findsNothing,
          );
        }
      }
      // The way ends far behind the main gate.
      expect(
        wayFrom(RoomId.yard, level: Level.fightBack).last.z,
        farAssemblyZ,
      );
      expect(wayFrom(RoomId.foyer).last.z, courtyardAssemblyZ);
      semantics.dispose();
    });
  });

  group('the desk', () {
    testWidgets('traffic marks each computer, and high traffic says so', (
      tester,
    ) async {
      final marked = <String>[];
      await show(
        tester,
        Evidence(
          view: gameView(
            role: PlayerRole.warden,
            mission: RoomId.lab,
            marks: ['PC-01'],
            warden: WardenPanel(
              targets: ['PC-01', 'PC-02'],
              traffic: [
                TrafficRow(
                  id: 'PC-01',
                  megabytes: 92,
                  sendsTo: '203.0.113.48',
                ),
                TrafficRow(
                  id: 'PC-02',
                  megabytes: 7,
                  sendsTo: 'the school server',
                ),
              ],
            ),
          ),
          onMark: marked.add,
        ),
      );
      expect(find.text('92 MB/s, high'), findsOneWidget);
      expect(find.text('7 MB/s'), findsOneWidget);
      expect(find.text('to 203.0.113.48'), findsOneWidget);
      expect(find.text('to the school server'), findsOneWidget);
      expect(find.text('Marked'), findsOneWidget);
      await tester.tap(find.text('Mark'));
      expect(marked, ['PC-02']);
    });

    testWidgets('sign-ins show from which room', (tester) async {
      await show(
        tester,
        Evidence(
          view: gameView(
            role: PlayerRole.warden,
            mission: RoomId.cafeteria,
            warden: WardenPanel(
              targets: ['R. Menon'],
              signIns: [SignIn(person: 'R. Menon', place: 'Workshop')],
            ),
          ),
          onMark: (_) {},
        ),
      );
      expect(find.text('Workshop'), findsOneWidget);
      expect(find.text('Mark the people board'), findsOneWidget);
      expect(find.text('Mark the account terminal'), findsOneWidget);
    });

    Future<List<String>> decide(
      WidgetTester tester,
      MissionStep step, {
      String? target,
    }) async {
      final done = <String>[];
      await show(
        tester,
        Decision(
          view: gameView(
            role: PlayerRole.warden,
            step: step,
            warden: WardenPanel(targets: ['Email 1', 'Email 2']),
          ),
          target: target,
          onPick: (id) => done.add('pick $id'),
          onAuthorize: (id) => done.add('approve $id'),
        ),
      );
      return done;
    }

    testWidgets('nothing can be approved before the evacuee acts', (
      tester,
    ) async {
      await decide(tester, MissionStep.investigate);
      expect(find.text('Block email'), findsNothing);
    });

    testWidgets('it takes a target to approve', (tester) async {
      var done = await decide(tester, MissionStep.authorize);
      expect(
        find.text('Which email did your partner report?'),
        findsOneWidget,
      );
      await tester.tap(find.text('Block email'));
      await tester.tap(find.text('Email 2'));
      expect(done, ['pick Email 2']);

      done = await decide(tester, MissionStep.authorize, target: 'Email 2');
      await tester.tap(find.text('Block email'));
      expect(done, ['approve Email 2']);
    });

    testWidgets('the decision is in sight in a small window, at any level', (
      tester,
    ) async {
      final ids = [for (var i = 1; i <= 5; i++) 'S. Lindqvis$i'];
      final incidents = {
        RoomId.library: WardenPanel(
          targets: [for (var i = 1; i <= 5; i++) 'Email $i'],
          realSites: [
            for (var i = 1; i <= 5; i++) 'westhaven-services$i.test',
          ],
        ),
        RoomId.lab: WardenPanel(
          targets: [for (var i = 1; i <= 4; i++) 'PC-0$i'],
          traffic: [
            for (var i = 1; i <= 4; i++)
              TrafficRow(
                id: 'PC-0$i',
                megabytes: 88,
                sendsTo: '198.51.100.24$i',
              ),
          ],
        ),
        RoomId.cafeteria: WardenPanel(
          targets: ids,
          signIns: [
            for (final id in ids) SignIn(person: id, place: 'Science Lab'),
          ],
        ),
      };
      for (final MapEntry(key: room, value: panel) in incidents.entries) {
        final approved = <String>[];
        // The space it gets in a window of 1280 by 600.
        await show(
          tester,
          Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640, maxHeight: 390),
              child: Incident(
                view: gameView(
                  role: PlayerRole.warden,
                  mission: room,
                  step: MissionStep.authorize,
                  warden: panel,
                ),
                target: panel.targets.last,
                onPick: (_) {},
                onMark: (_) {},
                onAuthorize: approved.add,
              ),
            ),
          ),
        );
        final button = find.byType(FilledButton);
        expect(tester.getBottomLeft(button).dy, lessThan(390));
        await tester.tap(button);
        expect(approved, [panel.targets.last]);
      }
    });

    testWidgets('the records upstairs show what only the warden knows', (
      tester,
    ) async {
      Future<void> records(RoomId room, WardenPanel panel) => show(
        tester,
        Evidence(
          view: gameView(
            role: PlayerRole.warden,
            level: Level.blackout,
            mission: room,
            warden: panel,
          ),
          onMark: (_) {},
        ),
        size: const Size(390, 844),
        touch: true,
      );
      await records(
        RoomId.serverRoom,
        WardenPanel(targets: ['Drive A'], attackBegan: '14:05'),
      );
      expect(find.text('14:05'), findsOneWidget);
      expect(find.text('Mark the backup drives'), findsOneWidget);
      await records(
        RoomId.staffRoom,
        WardenPanel(
          targets: ['A. Brook'],
          accounts: [
            AccountRow(
              person: 'A. Brook',
              allowed: ['Door locks', 'Health files', 'Room bookings'],
            ),
          ],
        ),
      );
      expect(
        find.text('Door locks, Health files, Room bookings'),
        findsOneWidget,
      );
      await records(
        RoomId.broadcast,
        WardenPanel(
          targets: ['Caller 1'],
          contacts: [
            StaffContact(
              person: 'Head of Safety',
              phone: '204',
              isOnDuty: false,
            ),
          ],
        ),
      );
      expect(find.text('Off duty'), findsOneWidget);
    });

    testWidgets('the plan has two floors, with the way by the stairs', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      for (final size in const [Size(1366, 768), Size(390, 844)]) {
        await show(
          tester,
          Align(
            alignment: Alignment.topLeft,
            child: FloorPlan(
              level: Level.blackout,
              person: (x: 0, z: 3, floor: 0, yaw: 0),
              wayOut: wayFrom(
                RoomId.foyer,
                to: RoomId.staffRoom,
                level: Level.blackout,
                stairs: RoomId.westStairs,
              ),
              smoke: const {RoomId.eastStairs: 0.7, RoomId.upperEast: 0.3},
              openDoors: DoorId.values.toSet(),
              dark: const {RoomId.library, RoomId.staffRoom},
              focus: RoomId.staffRoom,
              devices: devicesFor(RoomId.staffRoom).toList(),
              onMark: (_) {},
            ),
          ),
          size: size,
        );
        expect(
          find.bySemanticsLabel(RegExp('in the Main Hall')),
          findsOneWidget,
        );
        // Upstairs is drawn above the ground floor.
        final plan = PlanLayout.of(Level.blackout);
        expect(plan.at(-18, -5, 1).dy, lessThan(plan.at(-18, -5).dy - 10));
        expect(find.text('Duty board'), findsOneWidget);
      }
      semantics.dispose();
    });

    testWidgets('the blackout panel asks for light, and for safe stairs', (
      tester,
    ) async {
      final done = <String>[];
      Future<void> panel(GameView view) => show(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: BlackoutPanel(
            view,
            onPower: (zone) => done.add(zone.name),
            onStairs: (stairs) => done.add(stairs.name),
          ),
        ),
        size: const Size(390, 844),
        touch: true,
      );
      final view = gameView(
        role: PlayerRole.warden,
        level: Level.blackout,
        mission: RoomId.staffRoom,
      ).copyWith(smokeByRoom: {'eastStairs': 0.8});
      // One question at a time: first the stairs.
      await panel(view);
      expect(find.textContaining('Switch on'), findsNothing);
      expect(find.text('East Stairs, smoke 80%'), findsOneWidget);
      await tester.tap(find.text('West Stairs, clear'));
      expect(done, ['westStairs']);

      // Then the light, once they are upstairs.
      final upstairs = view.copyWith(evacueeFloor: 1, stairs: 'westStairs');
      await panel(upstairs);
      expect(find.textContaining('Switch on First West'), findsOneWidget);
      await tester.tap(find.text('First West'));
      expect(done, ['westStairs', 'firstWest']);

      // With light there is nothing left to ask.
      await panel(upstairs.copyWith(poweredZone: PowerZone.firstWest.name));
      expect(find.textContaining('Stairs'), findsNothing);
      expect(find.textContaining('Switch on'), findsNothing);
    });

    testWidgets('the title keeps clear of the progress on a phone', (
      tester,
    ) async {
      await show(
        tester,
        Incident(
          view: gameView(
            role: PlayerRole.warden,
            mission: RoomId.foyer,
            warden: WardenPanel(targets: ['EC-31'], cards: []),
          ),
          target: null,
          onPick: (_) {},
          onMark: (_) {},
          onAuthorize: (_) {},
        ),
        size: const Size(390, 844),
        touch: true,
      );
      final title = tester.getRect(find.text('Locked corridor'));
      final progress = tester.getRect(find.text('0 / 3 secured'));
      expect(progress.left - title.right, greaterThanOrEqualTo(9));
    });

    testWidgets('devices on the plan can be marked', (tester) async {
      final marked = <String>[];
      await show(
        tester,
        FloorPlan(
          person: (x: 0, z: -2, floor: 0, yaw: 0),
          smoke: const {RoomId.library: 0.6},
          openDoors: const {DoorId.hallWest, DoorId.library},
          focus: RoomId.lab,
          wayOut: wayFrom(RoomId.lab),
          devices: devicesFor(RoomId.lab).toList(),
          marks: const {'PC-01'},
          onMark: marked.add,
        ),
      );
      for (final device in devicesFor(RoomId.lab)) {
        await tester.tap(find.text(device.id));
      }
      expect(marked, ['PC-01', 'PC-02', 'PC-03', 'PC-04']);
    });
  });

  group('the evacuee', () {
    Widget hud({RoomId mission = RoomId.library, Widget? movePad}) =>
        EvacueeHud(
          view: gameView(mission: mission).copyWith(
            hint: 'Read out each address.',
          ),
          tried: const {},
          onHint: () {},
          onSwitch: () {},
          prompt: (label: 'Open the mail terminal', ready: true),
          promptHeight: ValueNotifier(0.7),
          onUse: () {},
          movePad: movePad,
        );

    testWidgets('sees time, air, progress and what to do', (tester) async {
      await show(tester, hud());
      expect(find.text('5:00'), findsOneWidget);
      expect(find.text('90%'), findsOneWidget);
      expect(find.text('0 / 3  secured', findRichText: true), findsOneWidget);
      expect(find.text('Do the next thing.'), findsOneWidget);
      expect(find.text('Read out each address.'), findsOneWidget);
      expect(find.text('Open the mail terminal'), findsOneWidget);
    });

    testWidgets('learns the keys, or what to do with their fingers', (
      tester,
    ) async {
      await show(tester, hud(mission: RoomId.foyer));
      expect(find.text('to walk, Shift to run'), findsOneWidget);
      expect(find.text('Security desk (Tab)'), findsOneWidget);
      await show(tester, hud(mission: RoomId.foyer), touch: true);
      expect(find.text('Pad to walk, edge to run'), findsOneWidget);
      expect(find.text('Use'), findsOneWidget);
      expect(find.text('Security desk'), findsOneWidget);
      expect(find.textContaining('('), findsNothing);
    });

    testWidgets('keeps the thumb controls in place when the text changes', (
      tester,
    ) async {
      for (final size in const [Size(390, 844), Size(844, 390)]) {
        (Rect, Rect)? before;
        for (final (objective, ready) in [
          ('Scan it.', true),
          ('Read the number on your card to the warden. ' * 2, false),
        ]) {
          await show(
            tester,
            EvacueeHud(
              view: gameView().copyWith(objective: objective),
              tried: const {},
              onHint: () {},
              onSwitch: () {},
              prompt: (label: 'Scan the access card', ready: ready),
              promptHeight: ValueNotifier(0.4),
              onUse: () {},
              movePad: MovePad(onChanged: (_) {}),
            ),
            size: size,
            touch: true,
          );
          final place = (
            tester.getRect(find.byType(MovePad)),
            tester.getRect(find.byType(SwitchSeat)),
          );
          before ??= place;
          expect(place.$1, rectMoreOrLessEquals(before.$1, epsilon: 0.1));
          expect(place.$2, rectMoreOrLessEquals(before.$2, epsilon: 0.1));
        }
      }
    });

    testWidgets('has smaller letters on a phone, and buttons they can hit', (
      tester,
    ) async {
      await show(tester, hud(), size: const Size(1366, 768));
      final laptop = tester.getRect(find.text('Do the next thing.')).height;
      for (final size in const [Size(390, 844), Size(360, 740)]) {
        await show(tester, hud(), size: size, touch: true);
        final phone = tester.getRect(find.text('Do the next thing.')).height;
        expect(phone / laptop, inInclusiveRange(0.7, 0.85), reason: '$size');
        for (final button in find.byType(FilledButton).evaluate()) {
          final box = tester.getRect(find.byWidget(button.widget));
          expect(box.shortestSide, greaterThanOrEqualTo(39), reason: '$size');
        }
      }
    });

    testWidgets('loses a tutorial line with every step on a phone', (
      tester,
    ) async {
      Widget learning(Set<Control> tried) => EvacueeHud(
        view: gameView(mission: RoomId.foyer),
        tried: tried,
        onHint: () {},
        onSwitch: null,
        prompt: null,
        promptHeight: ValueNotifier(0.7),
        onUse: () {},
        movePad: null,
      );
      const phone = Size(390, 844);
      await show(tester, learning({Control.walk}), size: phone, touch: true);
      expect(find.text('Pad to walk'), findsNothing);
      expect(find.text('Tap to use'), findsOneWidget);
      await show(
        tester,
        learning({...Control.values}),
        size: phone,
        touch: true,
      );
      expect(find.text('Tap to use'), findsNothing);
      // A laptop has the space to show what is done.
      await show(tester, learning({...Control.values}));
      expect(find.text('to use things'), findsOneWidget);
    });

    testWidgets('can read the tutorial while there is news', (tester) async {
      for (final (size, touch, last) in const [
        (Size(390, 844), true, 'Tap to use'),
        (Size(360, 640), true, 'Tap to use'),
        (Size(844, 390), true, 'Tap to use'),
        (Size(1024, 768), true, 'Tap to use'),
        (Size(800, 700), false, 'to use things'),
        (Size(1024, 768), false, 'to use things'),
        (Size(1280, 600), false, 'to use things'),
        (Size(1366, 768), false, 'to use things'),
      ]) {
        await show(
          tester,
          hud(mission: RoomId.foyer),
          size: size,
          touch: touch,
        );
        final box = tester.getRect(
          find.ancestor(of: find.text(last), matching: find.byType(Plate)),
        );
        expect(
          box.bottom,
          lessThanOrEqualTo(
            (EvacueeHud.belowTutorial(size / PhoneSize.scaleFor(size)) - 5) *
                PhoneSize.scaleFor(size),
          ),
          reason: '$size, touch: $touch',
        );
      }
    });

    testWidgets('has nothing on top of each other on a phone', (tester) async {
      for (final size in const [Size(390, 844), Size(844, 390)]) {
        await show(
          tester,
          hud(movePad: MovePad(onChanged: (_) {})),
          size: size,
          touch: true,
        );
        final boxes = [
          for (final found in [
            find.text('5:00'),
            find.text('0 / 3  secured', findRichText: true),
            find.byType(HintAndSound),
            find.byType(SwitchSeat),
            find.widgetWithText(FilledButton, 'Use'),
            find.byType(MovePad),
            find.byType(Mission),
          ])
            tester.getRect(found),
        ];
        for (final (i, box) in boxes.indexed) {
          expect((Offset.zero & size).intersect(box), box);
          for (final other in boxes.skip(i + 1)) {
            expect(box.overlaps(other), isFalse, reason: '$box and $other');
          }
        }
      }
    });
  });

  group('walking with a thumb', () {
    test('a resting thumb stands still, and the edge is full speed', () {
      expect(walkFor(thumbAt(const Offset(5, 3))), Offset.zero);
      expect(walkFor(thumbAt(const Offset(0, -300))), const Offset(0, -1));
      final half = walkFor(thumbAt(const Offset(padRadius / 2, 0)));
      expect(half.dx, inExclusiveRange(0.3, 0.7));
    });

    testWidgets('works wherever the thumb lands, and stops when it lifts', (
      tester,
    ) async {
      final walked = <Offset>[];
      await show(
        tester,
        WalkZone(onChanged: walked.add),
        size: const Size(390, 844),
        touch: true,
      );
      final thumb = await tester.startGesture(const Offset(120, 600));
      expect(walked.last, Offset.zero);
      await thumb.moveBy(const Offset(0, -200));
      expect(walked.last, const Offset(0, -1));
      // The pad came along, so a short way back is enough to turn around.
      await thumb.moveBy(const Offset(0, 2 * padRadius));
      expect(walked.last.dy, greaterThan(0.9));
      await thumb.up();
      expect(walked.last, Offset.zero);
      // The right half is for looking around.
      final before = walked.length;
      await tester.tapAt(const Offset(300, 600));
      expect(walked, hasLength(before));
    });
  });

  group('the messages', () {
    late FakeServer server;
    late GameConnection seat;
    late Talk talk;

    Future<void> open(
      WidgetTester tester, {
      Size size = const Size(1366, 768),
      bool touch = false,
      double keyboard = 0,
    }) async {
      server = FakeServer();
      seat = GameConnection(
        () => server,
        SeatTicket(code: 'TEST', token: 'token'),
      );
      talk = Talk(seat);
      await show(
        tester,
        Stack(
          fit: StackFit.expand,
          children: [
            Align(alignment: Alignment.topLeft, child: TalkButton(talk)),
            Positioned.fill(child: IgnorePointer(child: PartnerSays(talk))),
            Positioned.fill(child: TalkLayer(talk)),
          ],
        ),
        size: size,
        touch: touch,
        keyboard: keyboard,
      );
    }

    Future<void> receive(
      WidgetTester tester,
      List<ChatMessage> messages,
    ) async {
      server.views.add(gameView(messages: messages));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    Future<void> leave(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      talk.dispose();
      seat.dispose();
    }

    testWidgets('announce what is new until it was read', (tester) async {
      await open(tester);
      await receive(tester, [ChatMessage(id: 1, mine: false, text: 'Old')]);
      expect(find.text('Talk (T)'), findsOneWidget);
      await receive(tester, [
        ChatMessage(id: 1, mine: false, text: 'Old'),
        ChatMessage(id: 2, mine: true, text: 'Mine'),
        ChatMessage(id: 3, mine: false, text: 'New'),
      ]);
      expect(find.text('Talk (T), 1 new'), findsOneWidget);
      expect(
        find.text('Your warden: New', findRichText: true),
        findsOneWidget,
      );
      talk.toggle();
      await tester.pump();
      expect(find.text('Old'), findsOneWidget);
      talk.close();
      await tester.pump();
      expect(find.text('Talk (T)'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('go out with one press, or typed with Enter', (tester) async {
      await open(tester);
      await receive(tester, []);
      talk.toggle();
      await tester.pump();
      expect(isTyping, isTrue);
      await tester.tap(find.text('Yes'));
      expect(talk.isOpen, isTrue);
      await tester.enterText(find.byType(TextField), '  On my way ');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();
      expect(talk.isOpen, isFalse);
      expect(isTyping, isFalse);
      expect(
        [for (final input in server.heard) (input.type, input.target)],
        [(InputType.say, 'Yes'), (InputType.say, 'On my way')],
      );
      await leave(tester);
    });

    testWidgets('leave the buttons of the lobby in reach', (tester) async {
      for (final (size, touch) in const [
        (Size(1366, 700), false),
        (Size(1280, 600), false),
        (Size(390, 844), true),
      ]) {
        for (final role in PlayerRole.values) {
          var started = 0;
          final server = FakeServer();
          final seat = GameConnection(
            () => server,
            SeatTicket(code: 'TEST', token: 'token'),
          );
          final talk = Talk(seat);
          final view = gameView(role: role, phase: GamePhase.lobby);
          usesTouch.value = touch;
          await show(
            tester,
            Stack(
              fit: StackFit.expand,
              children: [
                LobbyView(
                  view: view,
                  solo: false,
                  talk: talk,
                  onStart: () => started++,
                  onSwap: () {},
                  onLevel: (_) {},
                  onLeave: () {},
                ),
                TalkLayer(talk, lift: WayOnBelow.height),
              ],
            ),
            size: size,
            touch: touch,
          );
          server.views.add(view);
          await tester.pump();
          talk.toggle();
          await tester.pump();
          expect(
            tester
                .getRect(find.byType(TalkPanel))
                .overlaps(tester.getRect(find.text('Start the escape'))),
            isFalse,
            reason: '$size as $role',
          );
          await tester.tap(find.text('Start the escape'));
          expect(started, 1);
          await tester.pumpWidget(const SizedBox());
          talk.dispose();
          seat.dispose();
        }
      }
    });

    testWidgets('fit on a phone, also above its keyboard', (tester) async {
      for (final (size, keyboard) in const [
        (Size(390, 844), 0.0),
        (Size(390, 844), 336.0),
        (Size(844, 390), 0.0),
        (Size(844, 390), 200.0),
      ]) {
        await open(tester, size: size, touch: true, keyboard: keyboard);
        await receive(tester, [
          for (var i = 0; i < 10; i++)
            ChatMessage(id: i + 1, mine: i.isEven, text: 'A message ' * 12),
        ]);
        talk.toggle();
        await tester.pump();
        // Its keyboard only comes up when the player wants to type.
        expect(isTyping, isFalse);
        final panel = tester.getRect(find.byType(TalkPanel));
        final free = Offset.zero & Size(size.width, size.height - keyboard);
        expect(free.intersect(panel), panel);
        await tester.tap(find.byTooltip('Send'));
        await leave(tester);
      }
    });
  });

  testWidgets('a notice shows for a while and then leaves', (tester) async {
    Future<void> with_(Notice? notice) =>
        show(tester, NoticeHolder(notice: notice));
    final notice = Notice(id: 1, good: true, title: 'Done', text: 'A tip.');
    await with_(null);
    await with_(notice);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('A tip.'), findsOneWidget);
    // The same news again does not start over.
    await with_(notice);
    await tester.pump(const Duration(seconds: 8));
    expect(find.text('A tip.'), findsNothing);
    await tester.pumpAndSettle();
  });

  group('the lobby', () {
    Future<List<String>> lobby(WidgetTester tester, GameView view) async {
      final done = <String>[];
      await show(
        tester,
        LobbyView(
          view: view,
          solo: false,
          onStart: () => done.add('start'),
          onSwap: () => done.add('swap'),
          onLevel: done.add,
          onLeave: () => done.add('leave'),
        ),
      );
      return done;
    }

    testWidgets('waits for the second player', (tester) async {
      final done = await lobby(
        tester,
        gameView(phase: GamePhase.lobby).copyWith(
          partnerJoined: false,
          partnerConnected: false,
        ),
      );
      expect(find.text('TEST'), findsOneWidget);
      expect(find.textContaining('The game does not listen'), findsOneWidget);
      expect(find.text('Waiting for a player'), findsOneWidget);
      await tester.tap(find.text('Start the escape'));
      expect(done, isEmpty);
    });

    testWidgets('fits on one screen of a phone', (tester) async {
      await show(
        tester,
        LobbyView(
          view: gameView(phase: GamePhase.lobby),
          solo: false,
          onStart: () {},
          onSwap: () {},
          onLevel: (_) {},
          onLeave: () {},
        ),
        size: const Size(390, 844),
        touch: true,
      );
      final bar = tester.getRect(find.text('Start the escape'));
      expect(
        tester.getRect(find.text('Level 1: Lockdown')).bottom,
        lessThan(bar.top - 20),
      );
      // Only the player's own role is explained.
      expect(find.textContaining('You are inside.'), findsOneWidget);
      expect(find.textContaining('You run the security desk.'), findsNothing);
    });

    testWidgets('picks a level and starts', (tester) async {
      final done = await lobby(tester, gameView(phase: GamePhase.lobby));
      await tester.tap(find.text('Level 1: Lockdown'));
      await tester.tap(find.text('Start the escape'));
      expect(done, ['lockdown', 'start']);
    });
  });

  testWidgets('one person in two seats sees whose turn it is', (tester) async {
    for (final (role, label) in [
      (PlayerRole.evacuee, 'Security desk (Tab)'),
      (PlayerRole.warden, 'Evacuee (Tab)'),
    ]) {
      var switched = 0;
      await show(
        tester,
        SwitchSeat(
          view: gameView(role: role, step: MissionStep.authorize),
          onPressed: () => switched++,
        ),
      );
      await tester.tap(find.text(label));
      expect(switched, 1);
    }
  });

  testWidgets('the results show the score and every incident', (tester) async {
    var again = 0;
    Future<void> results(Size size) => show(
      tester,
      ResultView(
        view: gameView(phase: GamePhase.escaped).copyWith(
          result: GameResult(
            escaped: true,
            headline: 'You both made it',
            detail: 'The campus is secure.',
            secondsUsed: 278,
            roomsSecured: 3,
            wrongChoices: 1,
            air: 84,
            score: 875,
            grade: 'A',
            scoreParts: [
              ScorePart(label: 'Escape', points: 200, outOf: 200),
              ScorePart(label: 'Accuracy', points: 260, outOf: 300),
            ],
            incidents: [
              IncidentResult(
                room: 'library',
                threat: 'Phishing message',
                skill: 'Checking who really sent it',
                contained: true,
                wrongChoices: 1,
              ),
            ],
          ),
        ),
        onAgain: () => again++,
        onLeave: () {},
      ),
      size: size,
    );
    // The way on is in sight without scrolling.
    await results(const Size(360, 640));
    await tester.tap(find.text('Play again'));
    expect(again, 1);
    await results(const Size(1366, 768));
    expect(find.text('You both made it'), findsOneWidget);
    expect(find.text('A'), findsOneWidget);
    expect(find.text('4:38'), findsOneWidget);
    expect(find.text('875 / 1000', findRichText: true), findsOneWidget);
    expect(find.text('260 / 300'), findsOneWidget);
    expect(find.text('1 wrong choice'), findsOneWidget);
  });
}
