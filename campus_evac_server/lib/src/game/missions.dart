import 'dart:math';

import 'package:campus_evac_shared/campus_evac_shared.dart';

import '../generated/protocol.dart';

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

  factory Mission.of(RoomId room, Random random, {int decoys = 0}) =>
      switch (room) {
        RoomId.foyer => AccessMission(random),
        RoomId.library => PhishingMission(random, decoys: decoys),
        RoomId.lab => NetworkMission(random, decoys: decoys),
        RoomId.cafeteria => BadgeMission(random, decoys: decoys),
        RoomId.yard => GateMission(),
      };

  RoomId get room;

  /// Everything the players can choose from. Both see the same names, so they
  /// can say them to each other.
  List<String> get targets;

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
        RoomId.foyer || RoomId.yard => null,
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
    _ => _moveOn(role, room),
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
      'The reader is on the wall, to the right of the door.',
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
      'Press Mark next to a device. Your partner sees a marker on it.',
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
      preview: 'Some services will be slow after 22:00.',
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
    _ => _moveOn(role, room),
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
      for (final device in devicesIn(RoomId.lab)) device.id,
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
    _ => _moveOn(role, room),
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
    _ => _moveOn(role, room),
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

/// The way out. There is nothing to work out here, only a last thing to do
/// together.
class GateMission extends Mission {
  @override
  RoomId get room => RoomId.yard;

  @override
  String get answer => 'Emergency gate';

  @override
  List<String> get targets => [answer];

  @override
  Device deviceFor(String target) => deviceOf(DeviceKind.gateRelease);

  @override
  String objective(PlayerRole role, MissionStep step) => switch ((role, step)) {
    (PlayerRole.evacuee, MissionStep.evacuate) =>
      'Get to the green assembly point.',
    (PlayerRole.evacuee, MissionStep.authorize) =>
      'Ask your warden to release the gate.',
    (PlayerRole.evacuee, _) => 'Request the emergency gate.',
    (PlayerRole.warden, MissionStep.evacuate) =>
      'Guide your partner to the assembly point.',
    (PlayerRole.warden, MissionStep.authorize) => 'Approve the final release.',
    (PlayerRole.warden, _) => 'Your partner must request the emergency gate.',
  };

  @override
  List<String> hints(PlayerRole role, MissionStep step) => switch ((
    role,
    step,
  )) {
    (PlayerRole.evacuee, MissionStep.evacuate) => const [
      'Go through the gate. The assembly point is straight ahead.',
    ],
    (PlayerRole.evacuee, MissionStep.authorize) => const [
      'The gate opens as soon as your warden approves it.',
    ],
    (PlayerRole.evacuee, _) => const [
      'The gate release is on the post to the right of the gate.',
    ],
    (PlayerRole.warden, MissionStep.evacuate) => const [
      'The assembly point is on the far side of the yard.',
    ],
    (PlayerRole.warden, MissionStep.authorize) => const [
      'Press Approve release.',
    ],
    (PlayerRole.warden, _) => const [
      'Mark the gate release so your partner can find it.',
    ],
  };

  @override
  ({String title, String text}) get success => (
    title: 'Gate open',
    text: 'The alarm is clearing. Go to the assembly point.',
  );

  @override
  ({String title, String text}) get failure => success;
}

/// What to do once a room is secured.
String _moveOn(PlayerRole role, RoomId room) {
  final next = RoomId.values[room.index + 1].label;
  return role == PlayerRole.evacuee
      ? 'Go through the open door to the $next.'
      : 'Door open. Your partner can go to the $next.';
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
