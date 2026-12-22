import 'dart:math';

import 'package:campus_evac_shared/campus_evac_shared.dart';

import '../generated/protocol.dart';

/// One room's puzzle. The clues are split so that neither player can work out
/// [answerId] from their own screen.
abstract class Puzzle {
  RoomId get room;

  /// Never leaves the server.
  String get answerId;

  Set<String> get optionIds;

  /// Shown to both players after a right answer.
  String get lesson;

  void addEvacueeClues(EvacueePanel panel);
  void addWardenClues(WardenPanel panel);

  static Puzzle create(RoomId room, Random random) => switch (room) {
    RoomId.library => PhishingPuzzle(random),
    RoomId.lab => InfectedComputerPuzzle(random),
    RoomId.cafeteria => FakeBadgePuzzle(random),
    _ => throw ArgumentError('No puzzle in $room'),
  };
}

/// The order the evacuee meets the puzzles in.
const List<RoomId> puzzleOrder = [
  RoomId.library,
  RoomId.lab,
  RoomId.cafeteria,
];

/// Library: three emails on the evacuee's screen, the real staff domains on
/// the warden's. The fake domain is built the same way as the real ones, so it
/// only stands out against the warden's list. Each is a separate domain: a
/// subdomain of a real one would be genuine, which would teach the wrong thing.
class PhishingPuzzle extends Puzzle {
  PhishingPuzzle(Random random) {
    final campus = _pick(_campusNames, random);
    final domains = [
      '$campus.example',
      '$campus-campus.example',
      '$campus-staff.example',
      '$campus-office.example',
      '$campus-services.example',
      '$campus-online.example',
      '$campus-mail.example',
      '$campus-it.example',
    ]..shuffle(random);
    final real = domains.sublist(0, 4);
    final fake = domains[4];
    _staffDomains = [...real]..sort();

    final senders = [real[0], real[1], fake]..shuffle(random);
    final messages = [..._messages]..shuffle(random);
    for (var i = 0; i < senders.length; i++) {
      final message = messages[i];
      _emails.add(
        EmailClue(
          id: 'email-${i + 1}',
          senderName: message.name,
          senderAddress: '${message.mailbox}@${senders[i]}',
          subject: message.subject,
          body: message.body,
        ),
      );
      if (senders[i] == fake) answerId = 'email-${i + 1}';
    }
  }

  final List<EmailClue> _emails = [];
  late final List<String> _staffDomains;

  @override
  late final String answerId;

  @override
  RoomId get room => RoomId.library;

  @override
  Set<String> get optionIds => {for (final email in _emails) email.id};

  @override
  String get lesson =>
      'Phishing email reported. Its address was not on the staff list. '
      'Check the full sender address, not the name or how urgent it sounds.';

  @override
  void addEvacueeClues(EvacueePanel panel) => panel.emails = _emails;

  @override
  void addWardenClues(WardenPanel panel) => panel.staffDomains = _staffDomains;
}

/// Computer lab: the warden sees two machines sending a lot of data. One is a
/// scheduled backup, which only the evacuee can see on its screen.
class InfectedComputerPuzzle extends Puzzle {
  InfectedComputerPuzzle(this._random) {
    final hosts = <int>{};
    while (hosts.length < 4) {
      hosts.add(11 + _random.nextInt(230));
    }
    final outside = <int>{};
    while (outside.length < 4) {
      outside.add(2 + _random.nextInt(250));
    }
    final subnet = 10 + _random.nextInt(80);
    final addresses = [for (final host in hosts) '10.20.$subnet.$host'];
    // 203.0.113.0/24 is reserved for documentation, so it is never a real host.
    final destinations = [for (final host in outside) '203.0.113.$host'];

    final jobs = [..._Job.values]..shuffle(_random);
    for (var i = 0; i < jobs.length; i++) {
      final job = jobs[i];
      final id = 'pc-${i + 1}';
      _computers.add(
        ComputerClue(
          id: id,
          label: 'PC ${i + 1}',
          address: addresses[i],
          screen: switch (job) {
            _Job.backup => 'Backup running. Sending to ${destinations[i]}.',
            _Job.video => 'Recorded lecture playing.',
            _Job.quiet || _Job.infected => 'Locked. Nobody signed in.',
          },
        ),
      );
      _flows.add((
        address: addresses[i],
        destination: destinations[i],
        sent: switch (job) {
          _Job.backup || _Job.infected => 5200 + _random.nextInt(3200),
          _Job.video => 60 + _random.nextInt(60),
          _Job.quiet => 2 + _random.nextInt(12),
        },
        received: switch (job) {
          _Job.backup || _Job.infected => 70 + _random.nextInt(90),
          _Job.video => 4200 + _random.nextInt(2600),
          _Job.quiet => 4 + _random.nextInt(20),
        },
      ));
      if (job == _Job.infected) answerId = id;
    }
    _flows.sort((a, b) => a.address.compareTo(b.address));
  }

  final Random _random;
  final List<ComputerClue> _computers = [];
  final List<({String address, String destination, int sent, int received})>
  _flows = [];

  @override
  late final String answerId;

  @override
  RoomId get room => RoomId.lab;

  @override
  Set<String> get optionIds => {for (final pc in _computers) pc.id};

  @override
  String get lesson =>
      'Infected PC isolated. It was sending out data while nobody was using '
      'it. Heavy traffic is only suspicious when nothing on the machine '
      'explains it.';

  @override
  void addEvacueeClues(EvacueePanel panel) => panel.computers = _computers;

  /// Readings wobble by up to 8% so the warden's table looks live.
  @override
  void addWardenClues(WardenPanel panel) {
    int wobble(int value) =>
        (value * (0.92 + _random.nextDouble() * 0.16)).round();
    panel.traffic = [
      for (final flow in _flows)
        TrafficRow(
          address: flow.address,
          destination: flow.destination,
          sentKbps: wobble(flow.sent),
          receivedKbps: wobble(flow.received),
        ),
    ];
  }
}

enum _Job { backup, infected, video, quiet }

/// Cafeteria: one badge was used at two places too far apart to walk between
/// in time. The warden has the times, the evacuee has the walking distances.
class FakeBadgePuzzle extends Puzzle {
  FakeBadgePuzzle(Random random) {
    final places = [..._places]..shuffle(random);
    final pairs = [
      for (var a = 0; a < 5; a++)
        for (var b = a + 1; b < 5; b++) (places[a], places[b]),
    ]..shuffle(random);

    // The first badge is fake. The second is honest but was used just as
    // quickly, so the times alone do not give the fake one away.
    final fakeWalk = 6 + random.nextInt(4);
    final fakeGap = 3 + random.nextInt(fakeWalk - 4);
    final quickWalk = 2 + random.nextInt(fakeGap - 1);
    final walks = [fakeWalk, quickWalk, 4 + random.nextInt(4), 7];
    final gaps = [
      fakeGap,
      quickWalk + random.nextInt(fakeGap - quickWalk + 1),
      walks[2] + random.nextInt(4),
      walks[3] + 1 + random.nextInt(4),
    ];

    final numbers = <int>{};
    while (numbers.length < 4) {
      numbers.add(1000 + random.nextInt(9000));
    }
    final ids = [for (final number in numbers) 'B-$number'];
    final holders = [..._holders]..shuffle(random);
    answerId = ids.first;

    final uses = <({int minute, String badge, String place})>[];
    for (var i = 0; i < 4; i++) {
      final forward = random.nextBool();
      final (a, b) = pairs[i];
      final start = 17 * 60 + 20 + random.nextInt(25);
      uses
        ..add((minute: start, badge: ids[i], place: forward ? a : b))
        ..add((minute: start + gaps[i], badge: ids[i], place: forward ? b : a));
      _badges.add(
        BadgeClue(id: ids[i], holder: holders[i].$1, job: holders[i].$2),
      );
      _walkTimes.add(WalkTime(from: a, to: b, minutes: walks[i]));
    }
    // Two routes nobody used, so the list does not match the badges one to one.
    for (final (a, b) in pairs.sublist(4, 6)) {
      _walkTimes.add(WalkTime(from: a, to: b, minutes: 2 + random.nextInt(8)));
    }
    _badges.sort((a, b) => a.id.compareTo(b.id));
    _walkTimes.shuffle(random);
    uses.sort((a, b) {
      final byTime = a.minute.compareTo(b.minute);
      return byTime != 0 ? byTime : a.badge.compareTo(b.badge);
    });
    _entries = [
      for (final use in uses)
        EntryRow(
          time:
              '${use.minute ~/ 60}:'
              '${(use.minute % 60).toString().padLeft(2, '0')}',
          badge: use.badge,
          place: use.place,
        ),
    ];
  }

  final List<BadgeClue> _badges = [];
  final List<WalkTime> _walkTimes = [];
  late final List<EntryRow> _entries;

  @override
  late final String answerId;

  @override
  RoomId get room => RoomId.cafeteria;

  @override
  Set<String> get optionIds => {for (final badge in _badges) badge.id};

  @override
  String get lesson =>
      'Fake badge revoked. Nobody could have walked between those two doors '
      'in that time, so the badge had been copied.';

  @override
  void addEvacueeClues(EvacueePanel panel) {
    panel.badges = _badges;
    panel.walkTimes = _walkTimes;
  }

  @override
  void addWardenClues(WardenPanel panel) => panel.entries = _entries;
}

T _pick<T>(List<T> items, Random random) => items[random.nextInt(items.length)];

const _campusNames = [
  'northfield',
  'riverbend',
  'alderwood',
  'stonebridge',
  'westmoor',
  'hollybank',
];

/// Calm and urgent messages are mixed so the tone gives nothing away.
const _messages = [
  (
    name: 'Facilities Desk',
    mailbox: 'facilities',
    subject: 'Door codes changed tonight',
    body: 'Sign in to see your new door code before you leave the building.',
  ),
  (
    name: 'Payroll',
    mailbox: 'payroll',
    subject: 'Please confirm your bank details',
    body: 'We need your details by 6 pm or this month will be paid late.',
  ),
  (
    name: 'IT Help Desk',
    mailbox: 'helpdesk',
    subject: 'Your password expires today',
    body: 'Use the link below to keep your account open.',
  ),
  (
    name: 'Library Services',
    mailbox: 'library',
    subject: 'Two books are overdue',
    body: 'Open the attached list to see which books to return.',
  ),
  (
    name: 'Campus Security',
    mailbox: 'security',
    subject: 'Updated evacuation map',
    body: 'The new map is attached. Please read it before your next shift.',
  ),
  (
    name: 'Exams Office',
    mailbox: 'exams',
    subject: 'Room change for tomorrow',
    body: 'Check the attached timetable for your new room.',
  ),
];

const _places = [
  'North Gate',
  'Sports Hall',
  'Boiler House',
  'Car Park',
  'Science Block',
  'Main Office',
];

const _holders = [
  ('R. Okafor', 'Cleaner'),
  ('M. Lindqvist', 'Lecturer'),
  ('T. Banerjee', 'Technician'),
  ('J. Moreau', 'Caterer'),
  ('S. Tanaka', 'Librarian'),
  ('A. Castillo', 'Groundskeeper'),
];
