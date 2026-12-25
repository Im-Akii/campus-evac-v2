import 'dart:math';

import 'package:campus_evac_shared/campus_evac_shared.dart';

import '../generated/protocol.dart';
import 'theft.dart';

/// One room's job. The evacuee acts on a target there, then the warden
/// authorizes the same target from the desk.
///
/// The evidence is split so that each player alone is left with several
/// equally likely targets. Everything random comes from the caller, so tests
/// can replay any game.
///
/// Every person, place, system and address here is made up. The `.test` domain
/// is reserved and can never belong to anybody.
abstract class Mission {
  Mission();

  /// The puzzle of one place. The way out through the front doors goes by the
  /// courtyard it leads to.
  ///
  /// Only the last level needs [theft], and only there the front doors lead
  /// [onward].
  factory Mission.of(
    RoomId room,
    Random random, {
    int decoys = 0,
    bool onward = false,
    Theft? theft,
  }) => switch (room) {
    RoomId.foyer => AccessMission(random),
    RoomId.library => PhishingMission(random, decoys: decoys),
    RoomId.lab => NetworkMission(random, decoys: decoys),
    RoomId.cafeteria => BadgeMission(random, decoys: decoys),
    RoomId.serverRoom => BackupMission(random, decoys: decoys),
    RoomId.staffRoom => PrivilegeMission(random, decoys: decoys),
    RoomId.broadcast => AnnouncementMission(random, decoys: decoys),
    RoomId.yard => FrontDoorMission(onward: onward),
    RoomId.gym => WifiMission(random),
    RoomId.field => GateLockMission(random),
    RoomId.gate => TheftMission(theft!),
    _ => throw ArgumentError.value(room, 'room', 'Has no incident'),
  };

  /// The place the incident is named after.
  RoomId get room;

  /// Everything the players can choose from. Both see the same names, so they
  /// can say them to each other.
  List<String> get targets;

  /// The targets that the warden is shown. For all but one mission these are
  /// the same.
  List<String> get shownTargets => targets;

  /// Whether the warden can authorize [target] at all.
  bool accepts(String? target) => targets.contains(target);

  /// The right target. It must never reach a player while the room is open.
  String get answer;

  /// Where the evacuee stands to act on [target].
  Device deviceFor(String target);

  /// The attack a room is about, for the results. Null when it has none, in
  /// which case a wrong choice there costs nothing.
  static ({String threat, String skill})? incidentIn(RoomId room) =>
      switch (room) {
        RoomId.library => (
          threat: 'Phishing message',
          skill: 'Checking who really sent it',
        ),
        RoomId.lab => (
          threat: 'Compromised computer',
          skill: 'Judging traffic in context',
        ),
        RoomId.cafeteria => (
          threat: 'Copied badge',
          skill: 'Spotting impossible travel',
        ),
        RoomId.serverRoom => (
          threat: 'Damaged files',
          skill: 'Choosing a clean backup',
        ),
        RoomId.staffRoom => (
          threat: 'Too much access',
          skill: 'Giving only what a job needs',
        ),
        RoomId.broadcast => (
          threat: 'Fake announcement',
          skill: 'Calling back on a known number',
        ),
        RoomId.gym => (
          threat: 'Fake Wi-Fi',
          skill: 'Checking whose network it is',
        ),
        RoomId.gate => (
          threat: 'Stolen account',
          skill: 'Putting two halves together',
        ),
        _ => null,
      };

  /// Adds what the evacuee can read from where they stand.
  void addEvacueeClues(
    EvacueePanel panel,
    bool Function(Device device) isNear,
  ) {}

  void addWardenClues(WardenPanel panel) {}

  String objective(PlayerRole role, MissionStep step);

  /// Help for one player, gentle first. It may only explain the method.
  List<String> hints(PlayerRole role, MissionStep step);

  ({String title, String text}) get success;
  ({String title, String text}) get failure;
}

const _again = 'The smoke is closer. Compare your screens and try again.';

final _late =
    'It cost you ${outdoorPenalty.round()} seconds. Compare your screens and '
    'try again.';

/// The tutorial. The evacuee holds a card, the warden holds the record of
/// trusted cards, and the door needs both.
class AccessMission extends Mission {
  AccessMission(Random random) {
    final numbers = _distinct(random, 3, from: 21, to: 98);
    final people = [..._people]..shuffle(random);
    cards = [
      for (final (i, number) in numbers.indexed)
        AccessCard(id: 'EC-$number', issuedTo: people[i]),
    ];
    answer = cards[random.nextInt(cards.length)].id;
  }

  static const _people = [
    'Reception',
    'Night security',
    'Maintenance',
    'First aid',
    'Fire warden',
  ];

  late final List<AccessCard> cards;

  @override
  RoomId get room => RoomId.foyer;

  @override
  late final String answer;

  @override
  List<String> get targets => [for (final card in cards) card.id];

  @override
  Device deviceFor(String target) => deviceOf(DeviceKind.cardReader);

  @override
  void addWardenClues(WardenPanel panel) => panel.cards = cards;

  @override
  String objective(PlayerRole role, MissionStep step) => switch ((role, step)) {
    (PlayerRole.evacuee, MissionStep.takeCard) =>
      'Pick up the glowing access card.',
    (PlayerRole.evacuee, MissionStep.investigate) =>
      'Scan the card at the door reader.',
    (PlayerRole.evacuee, MissionStep.authorize) =>
      'Read your card number to the warden.',
    (PlayerRole.warden, MissionStep.takeCard) =>
      'Mark the access card so your partner can find it.',
    (PlayerRole.warden, MissionStep.investigate) =>
      'Your partner has the card. Mark the door reader.',
    (PlayerRole.warden, MissionStep.authorize) =>
      'Ask for the card number, then authorize that card.',
    _ => '',
  };

  @override
  List<String> hints(PlayerRole role, MissionStep step) => switch ((
    role,
    step,
  )) {
    (PlayerRole.evacuee, MissionStep.takeCard) => const [
      'The card is on the reception desk, ahead and to your left.',
      'Walk up to the desk with W, then press E.',
    ],
    (PlayerRole.evacuee, MissionStep.investigate) => const [
      'The reader is on the wall to the right of the red doors on the left.',
      'Stand in front of the reader and press E.',
    ],
    (PlayerRole.evacuee, _) => const [
      'Your card number is on your screen. Say it out loud.',
    ],
    (PlayerRole.warden, MissionStep.authorize) => const [
      'Ask what number is printed on the card.',
      'Choose that card in the record, then authorize it.',
    ],
    (PlayerRole.warden, _) => const [
      'Press a Mark button. Your partner sees a marker in that spot.',
    ],
  };

  @override
  ({String title, String text}) get success => (
    title: 'Door open',
    text: 'Tip: check who is asking before you grant access.',
  );

  @override
  ({String title, String text}) get failure => (
    title: 'Not that card',
    text: 'It is not the card at the door. Ask for the number again.',
  );
}

/// Three messages, one of them fake. Only the warden knows which domains are
/// trusted, and only the evacuee can see where each message came from.
class PhishingMission extends Mission {
  PhishingMission(Random random, {int decoys = 0}) {
    final count = 3 + decoys;
    final campus = _campuses[random.nextInt(_campuses.length)];
    final domains = [
      for (final word in [..._words]..shuffle(random)) '$campus-$word.test',
    ];
    // Real and fake domains come from the same list, so neither player can
    // tell them apart by how they look.
    final fake = random.nextInt(count);
    final senders = [..._senders]..shuffle(random);
    emails = [
      for (var i = 0; i < count; i++)
        EmailClue(
          id: 'Message ${i + 1}',
          senderName: senders[i].name,
          senderAddress: '${senders[i].mailbox}@${domains[i]}',
          subject: senders[i].subject,
          preview: senders[i].preview,
        ),
    ];
    answer = emails[fake].id;
    trusted = [
      for (var i = 0; i < count; i++)
        if (i != fake) domains[i],
      // One nobody used, so the list does not match the messages exactly.
      domains[count],
    ]..shuffle(random);
  }

  static const _campuses = [
    'northfield',
    'eastbrook',
    'marlowe',
    'oakridge',
    'westhaven',
    'linden',
  ];

  static const _words = [
    'mail',
    'office',
    'staff',
    'notices',
    'portal',
    'desk',
    'campus',
    'services',
  ];

  static const _senders = [
    (
      name: 'IT Help Desk',
      mailbox: 'helpdesk',
      subject: 'Planned maintenance tonight',
      preview: 'Some services will be slow.',
    ),
    (
      name: 'Library Services',
      mailbox: 'library',
      subject: 'Your reserved book is ready',
      preview: 'Collect it from the front desk.',
    ),
    (
      name: 'Facilities Team',
      mailbox: 'facilities',
      subject: 'Lift out of service',
      preview: 'Please use the east stairs.',
    ),
    (
      name: 'Exams Office',
      mailbox: 'exams',
      subject: 'Updated exam timetable',
      preview: 'Two rooms have changed.',
    ),
    (
      name: 'Student Records',
      mailbox: 'records',
      subject: 'Contact details for the new term',
      preview: 'It takes about a minute.',
    ),
    (
      name: 'Campus Catering',
      mailbox: 'catering',
      subject: 'New menu from Monday',
      preview: 'See you in the cafeteria.',
    ),
    (
      name: 'Parking Office',
      mailbox: 'parking',
      subject: 'Permit renewals are open',
      preview: 'Permits last until the summer.',
    ),
  ];

  late final List<EmailClue> emails;
  late final List<String> trusted;

  @override
  RoomId get room => RoomId.library;

  @override
  late final String answer;

  @override
  List<String> get targets => [for (final email in emails) email.id];

  @override
  Device deviceFor(String target) => deviceOf(DeviceKind.mailTerminal);

  @override
  void addEvacueeClues(
    EvacueePanel panel,
    bool Function(Device device) isNear,
  ) {
    if (isNear(deviceOf(DeviceKind.mailTerminal))) panel.emails = emails;
  }

  @override
  void addWardenClues(WardenPanel panel) => panel.trustedDomains = trusted;

  @override
  String objective(PlayerRole role, MissionStep step) => switch ((role, step)) {
    (PlayerRole.evacuee, MissionStep.investigate) =>
      'Find the fake message at the mail terminal.',
    (PlayerRole.evacuee, MissionStep.authorize) =>
      'Tell your warden which message you reported.',
    (PlayerRole.warden, MissionStep.investigate) =>
      'Find out which message has a fake sender.',
    (PlayerRole.warden, MissionStep.authorize) =>
      'Approve quarantine for the message your partner reported.',
    _ => '',
  };

  @override
  List<String> hints(PlayerRole role, MissionStep step) => switch ((
    role,
    step,
  )) {
    (PlayerRole.evacuee, MissionStep.investigate) => const [
      'Read out each address, starting from the @.',
      'Report the message whose domain is missing from the warden\'s list.',
    ],
    (PlayerRole.evacuee, _) => const [
      'Say the number of the message you reported.',
    ],
    (PlayerRole.warden, MissionStep.investigate) => const [
      'Ask for the part after the @ in each address.',
      'The fake sender uses a domain that is not on your list.',
    ],
    (PlayerRole.warden, _) => const [
      'Ask which message they reported, then choose the same one.',
    ],
  };

  @override
  ({String title, String text}) get success => (
    title: '$answer quarantined',
    text: 'Tip: a familiar name does not prove who sent it. Check the domain.',
  );

  @override
  ({String title, String text}) get failure => (
    title: 'Wrong message',
    text: _again,
  );
}

/// Four computers. Only the warden sees how busy each one is, and only the
/// evacuee can see whether there is a good reason for it.
class NetworkMission extends Mission {
  NetworkMission(Random random, {int decoys = 0}) {
    final ids = [
      for (final device in devicesFor(RoomId.lab)) device.id,
    ]..shuffle(random);
    final idle = _idle[random.nextInt(_idle.length)];
    final light = _light[random.nextInt(_light.length)];
    final heavy = [..._heavy]..shuffle(random);
    final busy = _distinct(random, 3, from: 58, to: 98);
    String task(int i) => '${heavy[i]}, ${20 + random.nextInt(70)}% done';

    answer = ids[0];
    final setup = {
      // Nothing on screen explains the traffic of the compromised computer.
      ids[0]: (idle, busy[0]),
      ids[1]: (task(0), busy[1]),
      // The same screen as the compromised one, but quiet.
      ids[2]: (idle, 2 + random.nextInt(12)),
      ids[3]: decoys > 0 ? (task(1), busy[2]) : (light, 2 + random.nextInt(12)),
    };
    computers = [
      for (final id in setup.keys.toList()..sort())
        ComputerClue(id: id, activity: setup[id]!.$1),
    ];
    traffic = [
      for (final id in setup.keys.toList()..sort())
        TrafficRow(id: id, megabytes: setup[id]!.$2),
    ];
  }

  static const _heavy = [
    'Nightly backup running',
    'Uploading a lecture video',
    'Copying class files to the server',
  ];

  static const _idle = [
    'Signed out. Nothing is running.',
    'Desktop locked. Nothing is running.',
    'Idle. No programs are open.',
  ];

  static const _light = [
    'A text document is open.',
    'A spreadsheet is open.',
    'A slide show is open.',
  ];

  late final List<ComputerClue> computers;
  late final List<TrafficRow> traffic;

  @override
  RoomId get room => RoomId.lab;

  @override
  late final String answer;

  @override
  List<String> get targets => [for (final row in traffic) row.id];

  @override
  Device deviceFor(String target) => deviceById(target)!;

  @override
  void addEvacueeClues(
    EvacueePanel panel,
    bool Function(Device device) isNear,
  ) {
    final seen = [
      for (final computer in computers)
        if (isNear(deviceById(computer.id)!)) computer,
    ];
    if (seen.isNotEmpty) panel.computers = seen;
  }

  @override
  void addWardenClues(WardenPanel panel) => panel.traffic = traffic;

  @override
  String objective(PlayerRole role, MissionStep step) => switch ((role, step)) {
    (PlayerRole.evacuee, MissionStep.investigate) =>
      'Find the compromised computer and isolate it.',
    (PlayerRole.evacuee, MissionStep.authorize) =>
      'Tell your warden which computer you isolated.',
    (PlayerRole.warden, MissionStep.investigate) =>
      'Find the computer that is busy for no good reason.',
    (PlayerRole.warden, MissionStep.authorize) =>
      'Authorize isolation for the computer your partner chose.',
    _ => '',
  };

  @override
  List<String> hints(PlayerRole role, MissionStep step) => switch ((
    role,
    step,
  )) {
    (PlayerRole.evacuee, MissionStep.investigate) => const [
      'Ask which computers are busy, then read out their screens.',
      'Isolate the busy one with nothing on screen to explain it.',
    ],
    (PlayerRole.evacuee, _) => const [
      'Say the number of the computer you isolated.',
    ],
    (PlayerRole.warden, MissionStep.investigate) => const [
      'Mark the busiest computers so your partner can check them.',
      'A busy computer can be fine. Ask what each screen shows.',
    ],
    (PlayerRole.warden, _) => const [
      'Ask which computer they isolated, then choose the same one.',
    ],
  };

  @override
  ({String title, String text}) get success => (
    title: '$answer isolated',
    text: 'Tip: heavy traffic alone proves nothing. Look for the reason.',
  );

  @override
  ({String title, String text}) get failure => (
    title: 'Wrong computer',
    text: _again,
  );
}

/// Each badge was seen twice. Only the warden knows how far apart in time, and
/// only the evacuee can see how long each route takes.
class BadgeMission extends Mission {
  BadgeMission(Random random, {int decoys = 0}) {
    final trips = 3 + max<int>(0, decoys - 1);
    final numbers = _distinct(random, trips + 1, from: 112, to: 989);
    final places = ([..._places]..shuffle(random)).take(5).toList();
    final pairs = [
      for (var a = 0; a < places.length; a++)
        for (var b = a + 1; b < places.length; b++)
          random.nextBool() ? (places[a], places[b]) : (places[b], places[a]),
    ]..shuffle(random);
    final gaps = ([
      for (var gap = 15; gap <= 45; gap += 5) gap,
    ]..shuffle(random)).take(trips).toList()..sort();
    // Which gap is impossible is an even draw, so neither the shortest nor the
    // longest is a good guess for the warden.
    final fake = random.nextInt(trips);
    final times = <RouteTime>[];
    final seen = <BadgeSighting>[];
    final minute = 14 * 60 + 2 + random.nextInt(50);

    void see(String badge, String place, int second) => seen.add(
      BadgeSighting(
        badge: badge,
        place: place,
        time: _clock(second),
        second: second,
      ),
    );

    for (var i = 0; i < trips; i++) {
      final (from, to) = pairs[i];
      final gap = gaps[i];
      times.add(
        RouteTime(
          from: from,
          to: to,
          seconds: i == fake
              ? gap + 15 + 5 * random.nextInt(4)
              : gap - 5 * (1 + random.nextInt(2)),
        ),
      );
      // Both times fall in the same minute, to keep the sums easy.
      final start = (minute + i) * 60 + random.nextInt(60 - gap);
      see('B-${numbers[i]}', from, start);
      see('B-${numbers[i]}', to, start + gap);
    }
    if (decoys > 0) {
      // Somebody badged twice at one door, which is perfectly normal.
      final start = (minute + trips) * 60 + random.nextInt(50);
      see('B-${numbers[trips]}', places.first, start);
      see('B-${numbers[trips]}', places.first, start + 3 + random.nextInt(5));
    }
    // A route nobody took, so the times alone say nothing.
    final (from, to) = pairs[trips];
    times.add(
      RouteTime(from: from, to: to, seconds: 15 + 5 * random.nextInt(9)),
    );

    answer = 'B-${numbers[fake]}';
    routes = times..shuffle(random);
    // The badges appear in no order that follows the gaps.
    final order = [
      for (final number in numbers.take(decoys > 0 ? trips + 1 : trips))
        'B-$number',
    ]..shuffle(random);
    sightings = [
      for (final badge in order) ...seen.where((event) => event.badge == badge),
    ];
    final holders = [..._holders]..shuffle(random);
    badges = [
      for (final (i, id) in ([...order]..sort()).indexed)
        BadgeClue(id: id, holder: holders[i].name, job: holders[i].job),
    ];
  }

  static const _places = [
    'Library',
    'Sports Hall',
    'Lecture Theatre',
    'North Gate',
    'Workshop',
    'Cafeteria',
    'Gallery',
    'Car Park',
  ];

  static const _holders = [
    (name: 'R. Menon', job: 'Catering'),
    (name: 'T. Okoro', job: 'Library'),
    (name: 'L. Varga', job: 'Teaching'),
    (name: 'S. Lindqvist', job: 'Security'),
    (name: 'A. Farouk', job: 'Maintenance'),
    (name: 'J. Tanaka', job: 'Reception'),
    (name: 'M. Castell', job: 'Sports'),
  ];

  late final List<BadgeClue> badges;
  late final List<RouteTime> routes;
  late final List<BadgeSighting> sightings;

  @override
  RoomId get room => RoomId.cafeteria;

  @override
  late final String answer;

  @override
  List<String> get targets => [for (final badge in badges) badge.id];

  @override
  Device deviceFor(String target) => deviceOf(DeviceKind.badgeTerminal);

  @override
  void addEvacueeClues(
    EvacueePanel panel,
    bool Function(Device device) isNear,
  ) {
    if (isNear(deviceOf(DeviceKind.badgeTerminal))) panel.badges = badges;
    if (isNear(deviceOf(DeviceKind.directory))) panel.routes = routes;
  }

  @override
  void addWardenClues(WardenPanel panel) => panel.sightings = sightings;

  @override
  String objective(PlayerRole role, MissionStep step) => switch ((role, step)) {
    (PlayerRole.evacuee, MissionStep.investigate) =>
      'Read the directory, then revoke the copied badge.',
    (PlayerRole.evacuee, MissionStep.authorize) =>
      'Tell your warden which badge you revoked.',
    (PlayerRole.warden, MissionStep.investigate) =>
      'Find the badge that moved faster than anyone can walk.',
    (PlayerRole.warden, MissionStep.authorize) =>
      'Approve revocation for the badge your partner chose.',
    _ => '',
  };

  @override
  List<String> hints(PlayerRole role, MissionStep step) => switch ((
    role,
    step,
  )) {
    (PlayerRole.evacuee, MissionStep.investigate) => const [
      'The directory on the far wall shows how long each route takes.',
      'A copied badge covers a route in less time than the directory says.',
    ],
    (PlayerRole.evacuee, _) => const [
      'Say the number of the badge you revoked.',
    ],
    (PlayerRole.warden, MissionStep.investigate) => const [
      'Read out where each badge was seen, and how far apart.',
      'Ask how long each route takes. One badge was too quick.',
    ],
    (PlayerRole.warden, _) => const [
      'Ask which badge they revoked, then choose the same one.',
    ],
  };

  @override
  ({String title, String text}) get success => (
    title: 'Badge $answer revoked',
    text:
        'Tip: impossible travel can mean a stolen or copied badge. It is worth '
        'a closer look.',
  );

  @override
  ({String title, String text}) get failure => (
    title: 'Wrong badge',
    text: _again,
  );
}

/// Backup drives, one of which can be trusted. Only the evacuee can read the
/// drives, and only the warden knows when the attack began.
class BackupMission extends Mission {
  BackupMission(Random random, {int decoys = 0}) {
    const good = 3;
    final failed = max(1, decoys);
    final count = good + failed;
    // Minutes since midnight, a quarter of an hour or more apart.
    var minute = 9 * 60 + random.nextInt(60);
    final times = [
      for (var i = 0; i < count; i++) minute += 25 + random.nextInt(50),
    ];
    final order = [for (var i = 0; i < count; i++) i]..shuffle(random);
    final broken = order.take(failed).toSet();
    final whole = [
      for (var i = 0; i < count; i++)
        if (!broken.contains(i)) i,
    ];
    // Any of the good ones can be the last before the attack, so the times
    // alone say nothing.
    final pick = random.nextInt(whole.length);
    final from = whole[pick];
    final to = pick + 1 < whole.length ? whole[pick + 1] : count;
    final last = from + random.nextInt(to - from);
    final after = last + 1 < count ? times[last + 1] : times[last] + 40;
    final gap = after - times[last];
    attackBegan = _time(times[last] + 5 + random.nextInt(max(1, gap - 10)));

    // The names are in another order than the times.
    final places = [for (var i = 0; i < count; i++) i]..shuffle(random);
    drives = [
      for (final (i, place) in places.indexed)
        DriveClue(
          id: 'Drive ${String.fromCharCode(65 + i)}',
          made: _time(times[place]),
          isComplete: !broken.contains(place),
        ),
    ];
    answer = drives[places.indexOf(from)].id;
  }

  late final List<DriveClue> drives;
  late final String attackBegan;

  static String _time(int minutes) => [
    minutes ~/ 60,
    minutes % 60,
  ].map((part) => '$part'.padLeft(2, '0')).join(':');

  @override
  RoomId get room => RoomId.serverRoom;

  @override
  late final String answer;

  @override
  List<String> get targets => [for (final drive in drives) drive.id];

  @override
  Device deviceFor(String target) => deviceOf(DeviceKind.backupRack);

  @override
  void addEvacueeClues(
    EvacueePanel panel,
    bool Function(Device device) isNear,
  ) {
    if (isNear(deviceOf(DeviceKind.backupRack))) panel.drives = drives;
  }

  @override
  void addWardenClues(WardenPanel panel) => panel.attackBegan = attackBegan;

  @override
  String objective(PlayerRole role, MissionStep step) => switch ((role, step)) {
    (PlayerRole.evacuee, MissionStep.investigate) =>
      'Restore the newest good backup from before the attack.',
    (PlayerRole.evacuee, MissionStep.authorize) =>
      'Tell your warden which drive you chose.',
    (PlayerRole.warden, MissionStep.investigate) =>
      'Tell your partner when the attack began.',
    (PlayerRole.warden, MissionStep.authorize) =>
      'Approve the drive your partner chose.',
    _ => '',
  };

  @override
  List<String> hints(PlayerRole role, MissionStep step) => switch ((
    role,
    step,
  )) {
    (PlayerRole.evacuee, MissionStep.investigate) => const [
      'Ask when the attack began. A later backup may hold the problem too.',
      'Leave out the drives that failed. Take the last one before the attack.',
    ],
    (PlayerRole.evacuee, _) => const ['Say the letter of the drive.'],
    (PlayerRole.warden, MissionStep.investigate) => const [
      'Your screen shows when the attack began. Read it out.',
      'Ask for the drives with a good light, and when each was made.',
    ],
    (PlayerRole.warden, _) => const [
      'Ask which drive they chose, then choose the same one.',
    ],
  };

  @override
  ({String title, String text}) get success => (
    title: '$answer restored',
    text:
        'Tip: a backup made after an attack may carry the problem with it. '
        'Keep older ones.',
  );

  @override
  ({String title, String text}) get failure => (
    title: 'Wrong drive',
    text: _again,
  );
}

/// Accounts and jobs. One account may use something its job does not need.
class PrivilegeMission extends Mission {
  PrivilegeMission(Random random, {int decoys = 0}) {
    final fakes = max(1, decoys);
    final count = 3 + fakes;
    final people = [..._people]..shuffle(random);
    final jobs = [..._jobs]..shuffle(random);
    final wrong = random.nextInt(count);
    // Somebody with less than they need is odd, but harmless.
    final short = (wrong + 1 + random.nextInt(count - 1)) % count;
    for (var i = 0; i < count; i++) {
      final areas = [..._areas]..shuffle(random);
      final size = 2 + random.nextInt(2);
      final needs = areas.take(size).toList();
      final allowed = [...needs];
      if (i == wrong) allowed[random.nextInt(size)] = areas[size];
      if (i == short) allowed.removeAt(random.nextInt(size));
      duties.add(
        DutyRow(person: people[i], job: jobs[i], needs: needs..sort()),
      );
      accounts.add(
        AccountRow(person: people[i], allowed: allowed..sort()),
      );
    }
    answer = people[wrong];
    accounts.sort((a, b) => a.person.compareTo(b.person));
  }

  static const _people = [
    'A. Brook',
    'C. Dune',
    'E. Frost',
    'G. Hale',
    'I. Lark',
    'M. Moss',
    'P. Reed',
    'T. Vale',
  ];

  static const _jobs = [
    'Librarian',
    'Cook',
    'Caretaker',
    'Exams officer',
    'Sports coach',
    'School nurse',
    'Office clerk',
  ];

  static const _areas = [
    'Cameras',
    'Door locks',
    'Exam papers',
    'Health files',
    'Pay records',
    'Room bookings',
    'Stock lists',
    'Timetable',
  ];

  final List<DutyRow> duties = [];
  final List<AccountRow> accounts = [];

  @override
  RoomId get room => RoomId.staffRoom;

  @override
  late final String answer;

  @override
  List<String> get targets => [for (final row in accounts) row.person];

  @override
  Device deviceFor(String target) => deviceOf(DeviceKind.dutyBoard);

  @override
  void addEvacueeClues(
    EvacueePanel panel,
    bool Function(Device device) isNear,
  ) {
    if (isNear(deviceOf(DeviceKind.dutyBoard))) panel.duties = duties;
  }

  @override
  void addWardenClues(WardenPanel panel) => panel.accounts = accounts;

  @override
  String objective(PlayerRole role, MissionStep step) => switch ((role, step)) {
    (PlayerRole.evacuee, MissionStep.investigate) =>
      'Find the account with access its job does not need.',
    (PlayerRole.evacuee, MissionStep.authorize) =>
      'Tell your warden whose access you removed.',
    (PlayerRole.warden, MissionStep.investigate) =>
      'Compare what each account may use with what its job needs.',
    (PlayerRole.warden, MissionStep.authorize) =>
      'Approve the account your partner chose.',
    _ => '',
  };

  @override
  List<String> hints(PlayerRole role, MissionStep step) => switch ((
    role,
    step,
  )) {
    (PlayerRole.evacuee, MissionStep.investigate) => const [
      'Read out one person at a time, with what their job needs.',
      'Look for something extra. Too little access is not the problem.',
    ],
    (PlayerRole.evacuee, _) => const ['Say the name you chose.'],
    (PlayerRole.warden, MissionStep.investigate) => const [
      'Go through the names one by one. Ask what each job needs.',
      'One account may use something that its job does not need.',
    ],
    (PlayerRole.warden, _) => const [
      'Ask whose access they removed, then choose the same name.',
    ],
  };

  @override
  ({String title, String text}) get success => (
    title: 'Access of $answer removed',
    text: 'Tip: give people only the access their job needs.',
  );

  @override
  ({String title, String text}) get failure => (
    title: 'Wrong account',
    text: _again,
  );
}

/// Announcements that wait to go out. Only one comes from the person it names,
/// and only the staff list can tell.
class AnnouncementMission extends Mission {
  AnnouncementMission(Random random, {int decoys = 0}) {
    final fakes = max(1, decoys);
    final count = 3 + fakes;
    final people = [..._people]..shuffle(random);
    final texts = [..._texts]..shuffle(random);
    final numbers = _distinct(random, count * 2 + 1, from: 201, to: 899);
    final real = random.nextInt(count);
    // One gives the right number of somebody who is not there today.
    final away = (real + 1 + random.nextInt(count - 1)) % count;
    announcements = [
      for (var i = 0; i < count; i++)
        AnnouncementClue(
          id: 'Announcement ${i + 1}',
          person: people[i],
          phone: '${i == real || i == away ? numbers[i] : numbers[count + i]}',
          text: texts[i],
        ),
    ];
    contacts = [
      for (var i = 0; i < count; i++)
        StaffContact(
          person: people[i],
          phone: '${numbers[i]}',
          isOnDuty: i != away,
        ),
      // Somebody who sent nothing.
      StaffContact(
        person: people[count],
        phone: '${numbers.last}',
        isOnDuty: random.nextBool(),
      ),
    ]..sort((a, b) => a.person.compareTo(b.person));
    answer = announcements[real].id;
  }

  static const _people = [
    'Head of Safety',
    'Head Teacher',
    'Night Manager',
    'Duty Nurse',
    'Site Manager',
    'Deputy Head',
    'Fire Officer',
  ];

  static const _texts = [
    'Everyone leave through the main hall.',
    'Stay away from the stairs until it is clear.',
    'Meet at the assembly point in the courtyard.',
    'Close every door behind you.',
    'Walk, do not use the lift.',
    'Leave your bags where they are.',
  ];

  late final List<AnnouncementClue> announcements;
  late final List<StaffContact> contacts;

  @override
  RoomId get room => RoomId.broadcast;

  @override
  late final String answer;

  @override
  List<String> get targets => [for (final item in announcements) item.id];

  @override
  Device deviceFor(String target) => deviceOf(DeviceKind.broadcastConsole);

  @override
  void addEvacueeClues(
    EvacueePanel panel,
    bool Function(Device device) isNear,
  ) {
    if (isNear(deviceOf(DeviceKind.broadcastConsole))) {
      panel.announcements = announcements;
    }
  }

  @override
  void addWardenClues(WardenPanel panel) => panel.contacts = contacts;

  @override
  String objective(PlayerRole role, MissionStep step) => switch ((role, step)) {
    (PlayerRole.evacuee, MissionStep.investigate) =>
      'Find the genuine announcement and play it.',
    (PlayerRole.evacuee, MissionStep.authorize) =>
      'Tell your warden which announcement you chose.',
    (PlayerRole.warden, MissionStep.investigate) =>
      'Check who really sent an announcement.',
    (PlayerRole.warden, MissionStep.authorize) =>
      'Approve the announcement your partner chose.',
    _ => '',
  };

  @override
  List<String> hints(PlayerRole role, MissionStep step) => switch ((
    role,
    step,
  )) {
    (PlayerRole.evacuee, MissionStep.investigate) => const [
      'Read out the sender and the number of each announcement.',
      'The genuine one has the right number, from somebody who is on duty.',
    ],
    (PlayerRole.evacuee, _) => const ['Say the number of the announcement.'],
    (PlayerRole.warden, MissionStep.investigate) => const [
      'Compare each number with your staff list.',
      'A right number is not enough. The person has to be on duty.',
    ],
    (PlayerRole.warden, _) => const [
      'Ask which announcement they chose, then choose the same one.',
    ],
  };

  @override
  ({String title, String text}) get success => (
    title: '$answer is on the air',
    text:
        'Tip: check an urgent request through a number you already know, not '
        'the one it gives you.',
  );

  @override
  ({String title, String text}) get failure => (
    title: 'Not a genuine one',
    text: _again,
  );
}

/// The way out. There is nothing to work out here, only a last thing to do
/// together.
class FrontDoorMission extends Mission {
  FrontDoorMission({this.onward = false});

  /// Whether the doors are only a part of the way, and not its end.
  final bool onward;

  @override
  RoomId get room => RoomId.yard;

  @override
  String get answer => 'Front doors';

  @override
  List<String> get targets => [answer];

  @override
  Device deviceFor(String target) => deviceOf(DeviceKind.gateRelease);

  @override
  String objective(PlayerRole role, MissionStep step) => switch ((role, step)) {
    (PlayerRole.evacuee, MissionStep.evacuate) =>
      'Get to the green assembly point.',
    (PlayerRole.evacuee, MissionStep.authorize) =>
      'Ask your warden to release the front doors.',
    (PlayerRole.evacuee, _) =>
      'Get back to the front doors and request release.',
    (PlayerRole.warden, MissionStep.evacuate) =>
      'Guide your partner to the assembly point.',
    (PlayerRole.warden, MissionStep.authorize) => 'Approve the final release.',
    (PlayerRole.warden, _) =>
      'Guide your partner back to the front doors in the main hall.',
  };

  @override
  List<String> hints(PlayerRole role, MissionStep step) => switch ((
    role,
    step,
  )) {
    (PlayerRole.evacuee, MissionStep.evacuate) => const [
      'Run through the front doors. The assembly point is straight ahead.',
    ],
    (PlayerRole.evacuee, MissionStep.authorize) => const [
      'The doors open as soon as your warden approves it.',
    ],
    (PlayerRole.evacuee, _) => const [
      'The release is on the wall next to the front doors.',
    ],
    (PlayerRole.warden, MissionStep.evacuate) => const [
      'The assembly point is in the courtyard, straight out of the doors.',
    ],
    (PlayerRole.warden, MissionStep.authorize) => const [
      'Press Approve release.',
    ],
    (PlayerRole.warden, _) => const [
      'Mark the front door release so your partner can find it.',
    ],
  };

  @override
  ({String title, String text}) get success => (
    title: 'Front doors open',
    text: onward
        ? 'Get out. The gym is on the right of the courtyard.'
        : 'The way out is clear. Get to the assembly point.',
  );

  @override
  ({String title, String text}) get failure => success;
}

/// Networks with the same name in the gym. One comes from an access point that
/// belongs somewhere else. Only the scanner hears the codes, and only the
/// warden knows where each one belongs.
class WifiMission extends Mission {
  WifiMission(Random random) {
    const count = 4;
    final codes = <String>{};
    while (codes.length < count + 4) {
      codes.add(
        '${_letters[random.nextInt(_letters.length)]}'
        '${2 + random.nextInt(8)}-${10 + random.nextInt(90)}',
      );
    }
    final all = codes.toList();
    final fake = random.nextInt(count);
    networks = [
      for (var i = 0; i < count; i++)
        NetworkClue(id: 'Network ${i + 1}', name: _name, code: all[i]),
    ];
    answer = networks[fake].id;
    final places = [..._places]..shuffle(random);
    accessPoints = [
      for (var i = 0; i < count; i++)
        AccessPoint(code: all[i], place: i == fake ? places.first : _gym),
      // One of the gym that is silent, so that counting says nothing.
      AccessPoint(code: all[count], place: _gym),
      for (var i = 1; i <= 3; i++)
        AccessPoint(code: all[count + i], place: places[i]),
    ]..sort((a, b) => a.code.compareTo(b.code));
  }

  static const _name = 'Northgate-WiFi';
  static const _letters = 'ACEHKMPRTX';
  static const _gym = 'Gym';
  static const _places = ['Library', 'Cafeteria', 'Main Hall', 'Staff Room'];

  late final List<NetworkClue> networks;
  late final List<AccessPoint> accessPoints;

  @override
  RoomId get room => RoomId.gym;

  @override
  late final String answer;

  @override
  List<String> get targets => [for (final network in networks) network.id];

  @override
  Device deviceFor(String target) => deviceOf(DeviceKind.wifiScanner);

  @override
  void addEvacueeClues(
    EvacueePanel panel,
    bool Function(Device device) isNear,
  ) {
    if (isNear(deviceOf(DeviceKind.wifiScanner))) panel.networks = networks;
  }

  @override
  void addWardenClues(WardenPanel panel) => panel.accessPoints = accessPoints;

  @override
  String objective(PlayerRole role, MissionStep step) => switch ((role, step)) {
    (PlayerRole.evacuee, MissionStep.investigate) =>
      'Find the fake network at the scanner in the gym.',
    (PlayerRole.evacuee, MissionStep.authorize) =>
      'Tell your warden which network you blocked.',
    (PlayerRole.warden, MissionStep.investigate) =>
      'Find out which code does not belong in the gym.',
    (PlayerRole.warden, MissionStep.authorize) =>
      'Approve the network your partner blocked.',
    _ => '',
  };

  @override
  List<String> hints(PlayerRole role, MissionStep step) => switch ((
    role,
    step,
  )) {
    (PlayerRole.evacuee, MissionStep.investigate) => const [
      'The names are all the same. Read out the codes.',
      'Block the network whose code belongs to another place.',
    ],
    (PlayerRole.evacuee, _) => const ['Say the number of the network.'],
    (PlayerRole.warden, MissionStep.investigate) => const [
      'Ask for the code of each network, and look it up in your list.',
      'A code from your list can still be in the wrong place.',
    ],
    (PlayerRole.warden, _) => const [
      'Ask which network they blocked, then choose the same one.',
    ],
  };

  @override
  ({String title, String text}) get success => (
    title: '$answer blocked',
    text:
        'Tip: anybody can copy the name of a network. The name does not prove '
        'whose it is.',
  );

  @override
  ({String title, String text}) get failure => (
    title: 'Wrong network',
    text: _late,
  );
}

/// The gate to the sports field, which the hacker locks again right in front of
/// the evacuee. Its panel shows a code, and only the warden can enter it.
class GateLockMission extends Mission {
  GateLockMission(Random random) {
    answer = '${1000 + random.nextInt(9000)}';
  }

  /// Whether the gate has shut. Before that there is nothing to do.
  bool isShut = false;

  @override
  RoomId get room => RoomId.field;

  @override
  late final String answer;

  @override
  List<String> get targets => isShut ? [answer] : const [];

  /// The warden has to hear the code from the evacuee.
  @override
  List<String> get shownTargets => const [];

  @override
  bool accepts(String? target) =>
      target != null && RegExp(r'^\d{4}$').hasMatch(target);

  @override
  Device deviceFor(String target) => deviceOf(DeviceKind.gatePanel);

  @override
  void addEvacueeClues(
    EvacueePanel panel,
    bool Function(Device device) isNear,
  ) {
    if (isShut && isNear(deviceOf(DeviceKind.gatePanel))) {
      panel.gateCode = answer;
    }
  }

  @override
  String objective(PlayerRole role, MissionStep step) => switch ((role, step)) {
    (PlayerRole.evacuee, MissionStep.investigate) =>
      isShut
          ? 'Read the code on the panel next to the gate.'
          : 'Run through the gate to the sports field.',
    (PlayerRole.evacuee, MissionStep.authorize) =>
      'Tell your warden the four digits.',
    (PlayerRole.warden, MissionStep.investigate) =>
      isShut
          ? 'The hacker locked the gate again. Ask for the code on its panel.'
          : 'The gate to the field is open. Send your partner through.',
    (PlayerRole.warden, MissionStep.authorize) =>
      'Enter the code that your partner reads out.',
    _ => '',
  };

  @override
  List<String> hints(PlayerRole role, MissionStep step) => switch ((
    role,
    step,
  )) {
    (PlayerRole.evacuee, MissionStep.investigate) => const [
      'The panel stands to the left of the gate.',
    ],
    (PlayerRole.evacuee, _) => const [
      'The code is on your screen. Say it digit by digit.',
    ],
    (PlayerRole.warden, MissionStep.investigate) => const [
      'Your partner has to use the panel next to the gate first.',
    ],
    (PlayerRole.warden, _) => const [
      'Type the four digits, then press Open the gate.',
    ],
  };

  @override
  ({String title, String text}) get success => (
    title: 'Gate open',
    text: 'Now run, all the way across the field to the main gate.',
  );

  @override
  ({String title, String text}) get failure => (
    title: 'Not that code',
    text: 'The gate stays shut. Ask for the four digits again.',
  );
}

/// The end of the last level: whose account did the hacker steal? Each player
/// can only rule out some of the suspects.
class TheftMission extends Mission {
  TheftMission(this._theft);

  final Theft _theft;

  @override
  RoomId get room => RoomId.gate;

  @override
  String get answer => _theft.thief;

  @override
  List<String> get targets => _theft.suspects;

  @override
  Device deviceFor(String target) => deviceOf(DeviceKind.gateTerminal);

  @override
  String objective(PlayerRole role, MissionStep step) => switch ((role, step)) {
    (PlayerRole.evacuee, MissionStep.evacuate) =>
      'Run through the main gate to the assembly point.',
    (PlayerRole.evacuee, MissionStep.authorize) =>
      'Tell your warden whose account you locked.',
    (PlayerRole.evacuee, _) =>
      'Run to the main gate and lock the stolen account.',
    (PlayerRole.warden, MissionStep.evacuate) =>
      'Guide your partner through the main gate.',
    (PlayerRole.warden, MissionStep.authorize) =>
      'Approve the account that your partner locked.',
    (PlayerRole.warden, _) =>
      'Tell your partner whom your logs clear, and ask whom theirs clear.',
  };

  @override
  List<String> hints(PlayerRole role, MissionStep step) => switch ((
    role,
    step,
  )) {
    (PlayerRole.evacuee, MissionStep.evacuate) => const [
      'The assembly point is straight ahead, behind the gate.',
    ],
    (PlayerRole.evacuee, MissionStep.authorize) => const [
      'Say whose account you locked.',
    ],
    (PlayerRole.warden, MissionStep.evacuate) => const [
      'The assembly point is right behind the main gate.',
    ],
    (PlayerRole.warden, MissionStep.authorize) => const [
      'Ask whose account they locked, then choose the same name.',
    ],
    _ => const [
      'Each of you can clear some of the four. Compare who is left.',
      'Only one name is cleared by neither of you. That is the stolen account.',
    ],
  };

  @override
  ({String title, String text}) get success => (
    title: 'It was the account of $answer',
    text: 'The hacker is locked out, and the main gate is open. Run!',
  );

  @override
  ({String title, String text}) get failure => (
    title: 'Not that account',
    text: _late,
  );
}

/// [count] different whole numbers, each at least [from] and below [to].
List<int> _distinct(
  Random random,
  int count, {
  required int from,
  required int to,
}) {
  final out = <int>{};
  while (out.length < count) {
    out.add(from + random.nextInt(to - from));
  }
  return out.toList();
}

String _clock(int second) => [
  second ~/ 3600,
  second ~/ 60 % 60,
  second % 60,
].map((part) => '$part'.padLeft(2, '0')).join(':');
