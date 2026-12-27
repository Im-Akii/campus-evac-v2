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
    RoomId.cafeteria => PasswordMission(random, decoys: decoys),
    RoomId.serverRoom => BackupMission(random, decoys: decoys),
    RoomId.staffRoom => PrivilegeMission(random, decoys: decoys),
    RoomId.broadcast => CallerMission(random, decoys: decoys),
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
          threat: 'Phishing email',
          skill: 'Check where a link really leads',
        ),
        RoomId.lab => (
          threat: 'Data theft',
          skill: 'Ask why a computer sends so much',
        ),
        RoomId.cafeteria => (
          threat: 'Stolen password',
          skill: 'Check where an account signs in',
        ),
        RoomId.serverRoom => (
          threat: 'Ransomware',
          skill: 'Keep backups from before the attack',
        ),
        RoomId.staffRoom => (
          threat: 'Secret extra rights',
          skill: 'Give only the rights a job needs',
        ),
        RoomId.broadcast => (
          threat: 'Scam calls',
          skill: 'Check callers with a list you trust',
        ),
        RoomId.gym => (
          threat: 'Fake Wi-Fi',
          skill: 'A name does not prove whose it is',
        ),
        RoomId.gate => (
          threat: 'Stolen account',
          skill: 'Put together what each of you knows',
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

/// Urgent emails, one of them a trap. Only the evacuee can see where each button
/// really leads, and only the warden knows which websites the school uses.
class PhishingMission extends Mission {
  PhishingMission(Random random, {int decoys = 0}) {
    final count = 3 + decoys;
    final campus = _campuses[random.nextInt(_campuses.length)];
    final sites = [
      for (final word in [..._words]..shuffle(random)) '$campus-$word.test',
    ];
    // Real and fake websites come from the same list, and all the emails are
    // just as urgent, so neither player can tell them apart alone.
    final fake = random.nextInt(count);
    final letters = [..._letters]..shuffle(random);
    emails = [
      for (var i = 0; i < count; i++)
        EmailClue(
          id: 'Email ${i + 1}',
          senderName: letters[i].sender,
          subject: letters[i].subject,
          button: letters[i].button,
          link: sites[i],
        ),
    ];
    answer = emails[fake].id;
    realSites = [
      for (var i = 0; i < count; i++)
        if (i != fake) sites[i],
      // One nobody used, so the list does not match the emails exactly.
      sites[count],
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

  /// None of them fits one sender better than another.
  static const _words = [
    'portal',
    'online',
    'campus',
    'web',
    'connect',
    'service',
    'home',
    'direct',
  ];

  static const _letters = [
    (
      sender: 'IT Help Desk',
      subject: 'Your password expires in 1 hour',
      button: 'Keep my password',
    ),
    (
      sender: 'Pay Office',
      subject: 'We could not pay you this month',
      button: 'Check my bank details',
    ),
    (
      sender: 'Exams Office',
      subject: 'The exam papers were changed today',
      button: 'Open the papers',
    ),
    (
      sender: 'Security Team',
      subject: 'Somebody signed in to your account',
      button: 'Secure my account',
    ),
    (
      sender: 'Head Teacher',
      subject: 'I shared a file with you, read it now',
      button: 'Open the file',
    ),
    (
      sender: 'Mail Room',
      subject: 'Your parcel goes back in 30 minutes',
      button: 'Stop the return',
    ),
    (
      sender: 'Student Records',
      subject: 'Last reminder: a signature is missing',
      button: 'Sign now',
    ),
  ];

  late final List<EmailClue> emails;
  late final List<String> realSites;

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
  void addWardenClues(WardenPanel panel) => panel.realSites = realSites;

  @override
  String objective(PlayerRole role, MissionStep step) => switch ((role, step)) {
    (PlayerRole.evacuee, MissionStep.investigate) =>
      'Find the email that is a trap, at the mail terminal.',
    (PlayerRole.evacuee, MissionStep.authorize) =>
      'Tell your warden which email you reported.',
    (PlayerRole.warden, MissionStep.investigate) =>
      'Find out which email leads to a fake website.',
    (PlayerRole.warden, MissionStep.authorize) =>
      'Block the email your partner reported.',
    _ => '',
  };

  @override
  List<String> hints(PlayerRole role, MissionStep step) => switch ((
    role,
    step,
  )) {
    (PlayerRole.evacuee, MissionStep.investigate) => const [
      'Every email wants you to hurry. Read out where each button leads.',
      'Report the email whose website is missing from the warden\'s list.',
    ],
    (PlayerRole.evacuee, _) => const [
      'Say the number of the email you reported.',
    ],
    (PlayerRole.warden, MissionStep.investigate) => const [
      'Ask where the button in each email leads.',
      'The trap leads to a website that is not on your list.',
    ],
    (PlayerRole.warden, _) => const [
      'Ask which email they reported, then choose the same one.',
    ],
  };

  @override
  ({String title, String text}) get success => (
    title: 'You stopped a phishing attack',
    text:
        '$answer led to a fake website. In real life, check where a link '
        'really goes before you click.',
  );

  @override
  ({String title, String text}) get failure => (
    title: 'Wrong email',
    text: _again,
  );
}

/// Four computers. Only the warden sees how much each one sends and where to,
/// and only the evacuee can see whether there is a good reason for it.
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
    // These addresses are kept free for examples and belong to nobody.
    final outside = [
      for (final net in [..._nets]..shuffle(random))
        '$net.${2 + random.nextInt(250)}',
    ];

    answer = ids[0];
    final setup = {
      // Nothing on screen explains what the hacker's computer sends.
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
        TrafficRow(
          id: id,
          megabytes: setup[id]!.$2,
          // Busy ones all send to the outside, so an address proves nothing.
          sendsTo: setup[id]!.$2 > 40
              ? outside.removeLast()
              : 'the school server',
        ),
    ];
  }

  static const _heavy = [
    'Uploading a lesson video',
    'Sending class photos to the print shop',
    'Saving homework to online storage',
  ];

  static const _nets = ['192.0.2', '198.51.100', '203.0.113'];

  static const _idle = [
    'Signed out. Nothing is running.',
    'Screen locked. Nothing is running.',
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
      'Find the computer that sends our files out, and isolate it.',
    (PlayerRole.evacuee, MissionStep.authorize) =>
      'Tell your warden which computer you isolated.',
    (PlayerRole.warden, MissionStep.investigate) =>
      'Find the computer that sends files out for no good reason.',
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
      'Ask which computers send a lot, then read out their screens.',
      'Isolate the one that sends a lot with nothing open to explain it.',
    ],
    (PlayerRole.evacuee, _) => const [
      'Say the number of the computer you isolated.',
    ],
    (PlayerRole.warden, MissionStep.investigate) => const [
      'Mark the computers that send a lot to an address outside.',
      'An upload can be fine. Ask what is open on each screen.',
    ],
    (PlayerRole.warden, _) => const [
      'Ask which computer they isolated, then choose the same one.',
    ],
  };

  @override
  ({String title, String text}) get success => (
    title: 'You stopped a data theft',
    text:
        '$answer was sending our files to the hacker. In real life, ask why a '
        'computer sends so much.',
  );

  @override
  ({String title, String text}) get failure => (
    title: 'Wrong computer',
    text: _again,
  );
}

/// Accounts that are signed in. One of them is not where its owner is. Only the
/// evacuee can see where everybody is, and only the warden sees the sign-ins.
class PasswordMission extends Mission {
  PasswordMission(Random random, {int decoys = 0}) {
    final count = 3 + decoys;
    final people = ([..._people]..shuffle(random)).take(count + 1).toList();
    final places = ([..._places]..shuffle(random)).take(count + 1).toList();
    final stolen = random.nextInt(count);
    answer = people[stolen].name;
    // Everybody is somewhere else, and so is every sign-in. The hacker sits
    // where the last person is, who is not signed in at all. So neither list
    // looks odd by itself.
    board = [
      for (final (i, person) in people.indexed)
        PersonPlace(person: person.name, job: person.job, place: places[i]),
    ]..shuffle(random);
    signIns = [
      for (var i = 0; i < count; i++)
        SignIn(
          person: people[i].name,
          place: places[i == stolen ? count : i],
        ),
    ]..sort((a, b) => a.person.compareTo(b.person));
  }

  static const _people = [
    (name: 'R. Menon', job: 'Catering'),
    (name: 'T. Okoro', job: 'Library'),
    (name: 'L. Varga', job: 'Teaching'),
    (name: 'S. Lindqvist', job: 'Security'),
    (name: 'A. Farouk', job: 'Maintenance'),
    (name: 'J. Tanaka', job: 'Reception'),
    (name: 'M. Castell', job: 'Sports'),
  ];

  /// None of them is on the map, so nobody wonders why a room looks empty.
  static const _places = [
    'Art Room',
    'Kitchen',
    'Music Room',
    'Office',
    'Science Lab',
    'Sick Room',
    'Workshop',
  ];

  late final List<PersonPlace> board;
  late final List<SignIn> signIns;

  @override
  RoomId get room => RoomId.cafeteria;

  @override
  late final String answer;

  @override
  List<String> get targets => [for (final row in signIns) row.person];

  @override
  Device deviceFor(String target) => deviceOf(DeviceKind.accountTerminal);

  @override
  void addEvacueeClues(
    EvacueePanel panel,
    bool Function(Device device) isNear,
  ) {
    if (isNear(deviceOf(DeviceKind.accountTerminal))) panel.logins = targets;
    if (isNear(deviceOf(DeviceKind.peopleBoard))) panel.people = board;
  }

  @override
  void addWardenClues(WardenPanel panel) => panel.signIns = signIns;

  @override
  String objective(PlayerRole role, MissionStep step) => switch ((role, step)) {
    (PlayerRole.evacuee, MissionStep.investigate) =>
      'Read the people board, then reset the stolen password.',
    (PlayerRole.evacuee, MissionStep.authorize) =>
      'Tell your warden whose password you reset.',
    (PlayerRole.warden, MissionStep.investigate) =>
      'Find the account that is not where its owner is.',
    (PlayerRole.warden, MissionStep.authorize) =>
      'Approve the reset for the account your partner chose.',
    _ => '',
  };

  @override
  List<String> hints(PlayerRole role, MissionStep step) => switch ((
    role,
    step,
  )) {
    (PlayerRole.evacuee, MissionStep.investigate) => const [
      'The people board on the far wall shows who is in which room.',
      'One account is signed in where its owner is not. That is the hacker.',
    ],
    (PlayerRole.evacuee, _) => const [
      'Say whose password you reset.',
    ],
    (PlayerRole.warden, MissionStep.investigate) => const [
      'Go through the accounts one by one. Ask where each person is.',
      'Nobody can be in two rooms. One account is used by the hacker.',
    ],
    (PlayerRole.warden, _) => const [
      'Ask whose password they reset, then choose the same name.',
    ],
  };

  @override
  ({String title, String text}) get success => (
    title: 'You locked out a stolen password',
    text:
        'The hacker was signed in as $answer. In real life, turn on a second '
        'step to sign in, so that a password alone is not enough.',
  );

  @override
  ({String title, String text}) get failure => (
    title: 'Wrong account',
    text: _again,
  );
}

/// Ransomware has locked the files, and one backup can bring them back. Only the
/// evacuee can read the drives, and only the warden knows when it started.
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
      'Restore the newest good backup from before the ransomware.',
    (PlayerRole.evacuee, MissionStep.authorize) =>
      'Tell your warden which drive you chose.',
    (PlayerRole.warden, MissionStep.investigate) =>
      'Tell your partner when the ransomware started.',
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
      'Ask when the ransomware started. Backups made after that are locked too.',
      'Leave out the drives that failed. Take the last one before that time.',
    ],
    (PlayerRole.evacuee, _) => const ['Say the letter of the drive.'],
    (PlayerRole.warden, MissionStep.investigate) => const [
      'Your screen shows when the ransomware started. Read it out.',
      'Ask for the drives with a good light, and when each was made.',
    ],
    (PlayerRole.warden, _) => const [
      'Ask which drive they chose, then choose the same one.',
    ],
  };

  @override
  ({String title, String text}) get success => (
    title: 'You beat the ransomware',
    text:
        '$answer was clean, and our files are back. In real life, keep more '
        'than one backup, and never pay the hacker.',
  );

  @override
  ({String title, String text}) get failure => (
    title: 'Wrong drive',
    text: _again,
  );
}

/// Accounts and jobs. The hacker gave one account a right its job does not need.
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

  /// Teams that could need any mix of rights. With a job such as a nurse, the
  /// rights would have to fit, and the warden could guess from them.
  static const _jobs = [
    'Front office',
    'Back office',
    'Day team',
    'Night team',
    'Events team',
    'Support team',
    'Site team',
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
      'Find the account with a right that its job does not need.',
    (PlayerRole.evacuee, MissionStep.authorize) =>
      'Tell your warden whose rights you took away.',
    (PlayerRole.warden, MissionStep.investigate) =>
      'Compare the rights of each account with what its job needs.',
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
      'Look for one right too many. Too few are not the problem.',
    ],
    (PlayerRole.evacuee, _) => const ['Say the name you chose.'],
    (PlayerRole.warden, MissionStep.investigate) => const [
      'Go through the names one by one. Ask what each job needs.',
      'One account has a right that its job does not need.',
    ],
    (PlayerRole.warden, _) => const [
      'Ask whose rights they took away, then choose the same name.',
    ],
  };

  @override
  ({String title, String text}) get success => (
    title: 'You took the hacker\'s rights away',
    text:
        '$answer could use something the job does not need. In real life, give '
        'every account only the rights it needs.',
  );

  @override
  ({String title, String text}) get failure => (
    title: 'Wrong account',
    text: _again,
  );
}

/// Callers who all want something at once. Only one is who they say they are, and
/// only the staff list can tell.
class CallerMission extends Mission {
  CallerMission(Random random, {int decoys = 0}) {
    final fakes = max(1, decoys);
    final count = 3 + fakes;
    final people = [..._people]..shuffle(random);
    final wishes = [..._wishes]..shuffle(random);
    final numbers = _distinct(random, count * 2 + 1, from: 201, to: 899);
    final real = random.nextInt(count);
    // One shows the right number of somebody who is not there today. A number
    // on a screen can be faked as well.
    final away = (real + 1 + random.nextInt(count - 1)) % count;
    calls = [
      for (var i = 0; i < count; i++)
        CallClue(
          id: 'Caller ${i + 1}',
          person: people[i],
          phone: '${i == real || i == away ? numbers[i] : numbers[count + i]}',
          text: wishes[i],
        ),
    ];
    contacts = [
      for (var i = 0; i < count; i++)
        StaffContact(
          person: people[i],
          phone: '${numbers[i]}',
          isOnDuty: i != away,
        ),
      // Somebody who is not calling.
      StaffContact(
        person: people[count],
        phone: '${numbers.last}',
        isOnDuty: random.nextBool(),
      ),
    ]..sort((a, b) => a.person.compareTo(b.person));
    answer = calls[real].id;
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

  /// Any of them would be fine from the real person.
  static const _wishes = [
    'Open the back door for the fire crew, quickly!',
    'Switch off the alarm on the first floor. Now!',
    'Unlock the sick room, I need the first aid kit.',
    'Turn the cameras to the car park, hurry!',
    'Let me into the office, my key does not work.',
    'Start the fans in the corridor right away!',
  ];

  late final List<CallClue> calls;
  late final List<StaffContact> contacts;

  @override
  RoomId get room => RoomId.broadcast;

  @override
  late final String answer;

  @override
  List<String> get targets => [for (final call in calls) call.id];

  @override
  Device deviceFor(String target) => deviceOf(DeviceKind.callConsole);

  @override
  void addEvacueeClues(
    EvacueePanel panel,
    bool Function(Device device) isNear,
  ) {
    if (isNear(deviceOf(DeviceKind.callConsole))) panel.calls = calls;
  }

  @override
  void addWardenClues(WardenPanel panel) => panel.contacts = contacts;

  @override
  String objective(PlayerRole role, MissionStep step) => switch ((role, step)) {
    (PlayerRole.evacuee, MissionStep.investigate) =>
      'Find the one real caller, and put them through.',
    (PlayerRole.evacuee, MissionStep.authorize) =>
      'Tell your warden which caller you chose.',
    (PlayerRole.warden, MissionStep.investigate) =>
      'Check who is really on the phone.',
    (PlayerRole.warden, MissionStep.authorize) =>
      'Approve the caller your partner chose.',
    _ => '',
  };

  @override
  List<String> hints(PlayerRole role, MissionStep step) => switch ((
    role,
    step,
  )) {
    (PlayerRole.evacuee, MissionStep.investigate) => const [
      'Read out the name and the number of each caller.',
      'The real one has the right number, and is on duty today.',
    ],
    (PlayerRole.evacuee, _) => const ['Say which caller you put through.'],
    (PlayerRole.warden, MissionStep.investigate) => const [
      'Compare each number with your staff list.',
      'Scammers can fake a number. The person has to be on duty as well.',
    ],
    (PlayerRole.warden, _) => const [
      'Ask which caller they chose, then choose the same one.',
    ],
  };

  @override
  ({String title, String text}) get success => (
    title: 'You saw through the scam calls',
    text:
        'Only $answer was real. In real life, hang up and call back on a '
        'number you already know.',
  );

  @override
  ({String title, String text}) get failure => (
    title: 'That was a scammer',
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

/// Networks with the same name in the gym. One is the hacker's, with the code of
/// a Wi-Fi box that belongs somewhere else. Only the scanner hears the codes, and only the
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
      'Find the Wi-Fi code that does not belong in the gym.',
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
      'Anybody can copy a name. Read out the codes.',
      'Block the network whose code belongs in another room.',
    ],
    (PlayerRole.evacuee, _) => const ['Say the number of the network.'],
    (PlayerRole.warden, MissionStep.investigate) => const [
      'Ask for the code of each network, and look it up in your list.',
      'The hacker copied a code from another room. Find that one.',
    ],
    (PlayerRole.warden, _) => const [
      'Ask which network they blocked, then choose the same one.',
    ],
  };

  @override
  ({String title, String text}) get success => (
    title: 'You blocked a fake Wi-Fi',
    text:
        '$answer only copied our name. In real life, never type a password '
        'into a Wi-Fi you do not know.',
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
