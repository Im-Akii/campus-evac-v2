import 'dart:math';

import 'package:campus_evac_shared/campus_evac_shared.dart';

import '../generated/protocol.dart';
import 'hacker.dart';
import 'missions.dart';
import 'theft.dart';

/// How long a dropped player has to come back before the game ends.
const double rejoinSeconds = 10;

/// How long the team sees that a room is secured before the next incident, if
/// the evacuee does not walk on sooner.
const double securedSeconds = 4;

/// How close to the sports field the evacuee gets before the gate locks again.
/// Far enough that nobody can still slip through.
const double _slamDistance = 8;

/// Marks the warden can have up at once: enough to compare two devices.
const int maxMarks = 2;

/// Actions one player may take in a burst, and how fast that refills.
const double _actionBurst = 8;
const double _actionsPerSecond = 4;

/// Position reports handled per tick. The app sends two.
const int _movesPerTick = 40;

/// Messages a player can look back on. All of them go out with every view, so
/// there are only a few.
const int keptMessages = 10;

class _Seat {
  _Seat(this.token, this.role);
  final String token;
  PlayerRole role;
  bool connected = false;

  /// Was here before, and is not now.
  bool hasLeft = false;

  /// The number of the last action taken. Anything not above it is a repeat.
  int lastAction = 0;
  double actionBudget = _actionBurst;
}

/// One game between two players, and the only authority on what happens in it.
///
/// Time only moves through [tick], and randomness comes from the caller, so
/// tests can replay any situation.
class GameRoom {
  GameRoom(this.code, this._random) {
    _reset();
  }

  final String code;
  final Random _random;
  final List<_Seat> _seats = [];

  Level level = Level.lockdown;

  late GamePhase phase;
  late double _elapsed;
  late double _pausedFor;

  // The evacuee.
  late double _air;
  late double _x;
  late double _z;
  late int _floor;
  late double _yaw;

  /// Metres the evacuee may still walk. It only refills as time passes, so
  /// sending many small moves gains nothing.
  late double _moveBudget;
  int _movesThisTick = 0;
  int _correctionId = 0;

  /// The incidents of this game, in order, named after their places. It
  /// starts with the tutorial and ends with the way out.
  late List<RoomId> _plan;

  // The one being worked on.
  late Mission _mission;
  late MissionStep _step;

  /// What the evacuee acted on, until the warden authorizes something.
  String? _chosen;
  late double _securedFor;
  final List<String> _marks = [];
  final Set<String> _visited = {};

  // The whole campus.
  late bool _cardTaken;
  String? _isolated;
  final Set<DoorId> _openDoors = {};

  late SmokeSpread _smoke;

  /// The zone the warden switched on, and how long until it has power.
  PowerZone? _zone;
  double _powerIn = 0;

  /// The staircase the warden sends the evacuee to.
  RoomId? _stairs;

  /// Only on the last level.
  Hacker? _hacker;
  Theft? _theft;
  final Set<RoomId> _secured = {};
  final Map<RoomId, int> _wrongIn = {};

  // Hints.
  late double _idle;
  late int _hintLevel;
  late int _hintsAsked;

  /// What the players wrote to each other, with the token of who wrote it.
  final List<({int id, String from, String text})> _messages = [];
  int _messageId = 0;

  Notice? _notice;
  int _noticeId = 0;

  /// Whom the last solved puzzle cleared, and the only player who is told.
  ({String person, PlayerRole role})? _clearedNow;
  GameResult? _result;

  /// Hears about an escape, once per game. It must not keep the game waiting.
  void Function(Level level, GameResult result)? onEscape;

  void _reset() {
    phase = GamePhase.lobby;
    _elapsed = 0;
    _pausedFor = 0;
    _air = fullAir;
    _x = spawnX;
    _z = spawnZ;
    _floor = 0;
    _yaw = 0;
    _moveBudget = runSpeed * 0.5;
    _correctionId++;
    _cardTaken = false;
    _isolated = null;
    _openDoors.clear();
    _secured.clear();
    _wrongIn.clear();
    _hintsAsked = 0;
    _notice = null;
    _result = null;
    _prepare();
  }

  /// Makes a plan for the level.
  void _prepare() {
    const ground = [RoomId.library, RoomId.lab, RoomId.cafeteria];
    const first = [RoomId.staffRoom, RoomId.broadcast, RoomId.serverRoom];
    // Smoke fills one of the staircases. The other one is the way round. On the
    // last level it comes from the west.
    final west = level.hasHacker || _random.nextBool();

    // Half of the incidents on each floor, so that the stairs are climbed once.
    // The rooms near the smoke come first, and the way ends at the safe stairs.
    List<RoomId> two(List<RoomId> rooms) {
      double fromWest(RoomId room) => roomById(room).bounds.centerX;
      final picked = ([...rooms]..shuffle(_random)).take(2);
      return picked.toList()..sort(
        (a, b) => west
            ? fromWest(a).compareTo(fromWest(b))
            : fromWest(b).compareTo(fromWest(a)),
      );
    }

    _plan = [
      RoomId.foyer,
      ...switch (level) {
        Level.lockdown => [...ground, RoomId.yard],
        Level.blackout => [...two(ground), ...two(first), RoomId.yard],
        // Out through the front doors, and on across the grounds.
        Level.fightBack => [
          ...two(ground),
          RoomId.yard,
          RoomId.gym,
          RoomId.field,
          RoomId.gate,
        ],
      },
    ];
    _hacker = level.hasHacker ? Hacker(_random, incidents: 3) : null;
    _theft = level.hasHacker ? Theft(_random) : null;
    _clearedNow = null;
    _zone = null;
    _powerIn = 0;
    _stairs = null;
    _smoke = level.hasBlackout
        ? SmokeSpread(
            west ? RoomId.westStairs : RoomId.eastStairs,
            open: level.openRooms,
            startsAfter: 30,
            slowness: 1.4,
          )
        : SmokeSpread(
            RoomId.westCorridor,
            open: level.openRooms,
            startsAfter: level.hasHacker ? 80 : 100,
          );
    _begin(_plan.first);
  }

  /// Whether lights and terminals work in [room]. The halls and stairs always
  /// have weak emergency light.
  bool _hasPower(RoomId room) {
    if (!level.hasBlackout) return true;
    final zone = zoneOf(room);
    return zone == null || zone == _powered;
  }

  PowerZone? get _powered => _powerIn > 0 ? null : _zone;

  /// The doors that smoke passes quickly. On levels with a blackout, some that
  /// can be walked through are shut.
  Set<DoorId> get _drafty => {
    for (final id in _openDoors)
      if (standsOpen(
        doorById(id),
        blackout: level.hasBlackout,
        powered: _powered,
      ))
        id,
  };

  bool _switchPower(String? name) {
    final zone = PowerZone.values.asNameMap()[name];
    if (!level.hasBlackout || zone == null || zone == _zone) return false;
    _zone = zone;
    _powerIn = powerDelay;
    return true;
  }

  bool _chooseStairs(String? name) {
    final stairs = RoomId.values.asNameMap()[name];
    if (!level.hasBlackout || stairs == null || !stairs.isStairs) return false;
    if (stairs == _stairs) return false;
    _stairs = stairs;
    return true;
  }

  void _begin(RoomId room) {
    _mission = Mission.of(
      room,
      _random,
      decoys: level.extraDecoys,
      onward: _plan.last != RoomId.yard,
      theft: _theft,
    );
    _hacker?.forget();
    _step = room == RoomId.foyer
        ? MissionStep.takeCard
        : MissionStep.investigate;
    _chosen = null;
    _securedFor = 0;
    _marks.clear();
    _visited.clear();
    _forgetHints();
  }

  bool get isFull => _seats.length == 2;
  bool get isEmpty => !_seats.any((seat) => seat.connected);

  /// The current answer, for tests only. Views never include it.
  String get answerForTesting => _mission.answer;
  Mission get missionForTesting => _mission;
  List<RoomId> get planForTesting => _plan;
  RoomId get smokeSourceForTesting => _smoke.source;

  bool get _isRunning =>
      phase == GamePhase.playing || phase == GamePhase.paused;

  /// The first player takes [preferred]; the second gets the other role.
  ///
  /// Between games, the seat of a player who left is free again. Returns the
  /// token that lost its seat that way, if any.
  String? addSeat(String token, {PlayerRole preferred = PlayerRole.evacuee}) {
    final left = isFull && !_isRunning
        ? _seats.where((seat) => seat.hasLeft).firstOrNull
        : null;
    if (isFull && left == null) {
      throw GameException(message: 'That room already has 2 players.');
    }
    if (left != null) {
      _seats.remove(left);
      // Whoever comes next did not take part in that conversation.
      _messages.clear();
    }
    final role = _seats.isEmpty ? preferred : _other(_seats.single.role);
    _seats.add(_Seat(token, role));
    return left?.token;
  }

  void connect(String token) {
    _seat(token)
      ..connected = true
      ..hasLeft = false;
    if (phase == GamePhase.paused && _everyoneHere) phase = GamePhase.playing;
  }

  bool get _everyoneHere => isFull && _seats.every((seat) => seat.connected);

  void disconnect(String token) {
    _seat(token)
      ..connected = false
      ..hasLeft = true;
    if (phase == GamePhase.playing) {
      phase = GamePhase.paused;
      _pausedFor = 0;
    }
  }

  /// The tutorial has no time limit, no smoke and no air loss. All three start
  /// when its door opens.
  bool get _clockRunning => _secured.contains(RoomId.foyer);

  /// Moves the game forward by [seconds].
  void tick(double seconds) {
    _movesThisTick = 0;
    for (final seat in _seats) {
      seat.actionBudget = min(
        _actionBurst,
        seat.actionBudget + seconds * _actionsPerSecond,
      );
    }
    if (phase == GamePhase.paused) {
      _pausedFor += seconds;
      if (_pausedFor >= rejoinSeconds) {
        _finish(
          escaped: false,
          headline: 'Connection lost',
          detail: 'A player did not come back within 10 seconds.',
        );
      }
      return;
    }
    if (phase != GamePhase.playing) return;

    _powerIn = max(0, _powerIn - seconds);
    _hacker?.tick(seconds);
    _moveBudget = min(
      _moveBudget + seconds * runSpeed * 1.3,
      runSpeed * 1.5,
    );
    if (_clockRunning) {
      _elapsed += seconds;
      _smoke.tick(seconds * level.smokeSpeed, _drafty);
      _air = airAfter(_air, _smoke.thicknessIn(_evacueeRoom), seconds);
      if (_air <= 0) {
        _finish(
          escaped: false,
          headline: 'Out of air',
          detail: 'The smoke caught up with the evacuee.',
        );
        return;
      }
      if (_elapsed >= level.seconds) {
        _finish(
          escaped: false,
          headline: 'Out of time',
          detail: 'The campus was still locked down when time ran out.',
        );
        return;
      }
    }
    if (_step == MissionStep.secured) {
      _securedFor += seconds;
      final next = _next;
      if (_securedFor >= securedSeconds || _evacueeRoom == _placeOf(next)) {
        _begin(next);
      }
      return;
    }
    _idle += seconds;
    final wait = level.autoHintSeconds;
    if (wait != null && _idle >= wait) _showNextHint();
  }

  /// Applies one player action and says whether it was allowed. Anything that
  /// is not changes nothing.
  bool handle(String token, PlayerInput input) {
    final seat = _seat(token);
    if (input.type == InputType.move) {
      return seat.role == PlayerRole.evacuee && _move(input);
    }
    final number = input.action;
    if (number == null || number <= seat.lastAction) return false;
    if (seat.actionBudget < 1) return false;
    seat
      ..lastAction = number
      ..actionBudget -= 1;

    final playing = phase == GamePhase.playing;
    final evacuee = playing && seat.role == PlayerRole.evacuee;
    final warden = playing && seat.role == PlayerRole.warden;
    return switch (input.type) {
      InputType.move || InputType.here => false,
      InputType.takeCard => evacuee && _takeCard(),
      InputType.choose => evacuee && _choose(input.target),
      InputType.authorize => warden && _authorize(input.target),
      InputType.mark => warden && _mark(input.target),
      InputType.askHint => playing && _askHint(),
      InputType.power => warden && _switchPower(input.target),
      InputType.stairs => warden && _chooseStairs(input.target),
      InputType.start => _start(),
      InputType.swapRoles => _swapRoles(),
      InputType.setLevel => _setLevel(input.target),
      InputType.playAgain => _playAgain(),
      InputType.say => _tell(token, input.target),
    };
  }

  /// Passes on what a player wrote. This works at any time, so that a team can
  /// also talk in the lobby.
  bool _tell(String from, String? words) {
    if (words == null || !isFull) return false;
    final text = tidyMessage(words);
    if (text.isEmpty) return false;
    _messages.add((id: ++_messageId, from: from, text: text));
    if (_messages.length > keptMessages) _messages.removeAt(0);
    return true;
  }

  bool _start() {
    if (phase != GamePhase.lobby || !_everyoneHere) return false;
    _prepare();
    phase = GamePhase.playing;
    return true;
  }

  bool _swapRoles() {
    if (phase != GamePhase.lobby) return false;
    for (final seat in _seats) {
      seat.role = _other(seat.role);
    }
    return true;
  }

  bool _setLevel(String? name) {
    final chosen = Level.values.asNameMap()[name];
    if (phase != GamePhase.lobby || chosen == null) return false;
    if (!chosen.isReady) return false;
    level = chosen;
    return true;
  }

  bool _playAgain() {
    if (phase != GamePhase.escaped && phase != GamePhase.failed) return false;
    _reset();
    return true;
  }

  bool _move(PlayerInput input) {
    if (phase != GamePhase.playing || ++_movesThisTick > _movesPerTick) {
      return false;
    }
    final x = input.x;
    final z = input.z;
    final yaw = input.yaw;
    if (yaw != null && yaw.isFinite) _yaw = yaw;
    if (x == null || z == null) return false;

    final dx = x - _x;
    final dz = z - _z;
    final distance = sqrt(dx * dx + dz * dz);
    if (distance < 0.001) return true;

    // Walk the server's own copy toward the reported spot. If it cannot get
    // there, the app moved too fast or through something solid.
    var allowed = false;
    if (distance.isFinite && distance <= _moveBudget) {
      final reached = slideMove(_x, _z, dx, dz, _openDoors, floor: _floor);
      final missX = reached.x - x;
      final missZ = reached.z - z;
      allowed =
          missX * missX + missZ * missZ < 0.3 * 0.3 &&
          // On a landing the exact spot decides the floor, and the two copies
          // can be a hair apart.
          floorAfter(x, z, reached.floor) == input.floor &&
          canStand(x, z, _openDoors, floor: input.floor!);
    }
    if (!allowed) {
      _correctionId++;
      return false;
    }
    _moveBudget -= distance;
    _x = x;
    _z = z;
    _floor = input.floor!;
    // Walking up to a new device counts as getting somewhere.
    for (final device in devicesFor(_mission.room)) {
      if (canUse(device, _x, _z, floor: _floor) && _visited.add(device.id)) {
        _idle = 0;
      }
    }
    if (_mission case final GateLockMission lock
        when !lock.isShut && _isNearField) {
      lock.isShut = true;
      _openDoors.remove(DoorId.fieldGate);
      _forgetHints();
      _say((
        title: 'The gate locked again',
        text: 'The hacker is still in the system. Read the code on its panel.',
      ), good: false);
    }
    if (_step == MissionStep.evacuate && level.isOut(_x, _z)) {
      _finish(
        escaped: true,
        headline: 'You both made it',
        detail: 'The hacker is locked out and the school is safe.',
      );
    }
    return true;
  }

  bool get _isNearField {
    final gate = doorById(DoorId.fieldGate);
    final dx = _x - gate.x;
    final dz = _z - gate.z;
    return dx * dx + dz * dz < _slamDistance * _slamDistance;
  }

  bool _takeCard() {
    final card = deviceOf(DeviceKind.accessCard);
    if (_step != MissionStep.takeCard || !_isInReach(card)) return false;
    _cardTaken = true;
    _marks.remove(card.id);
    _step = MissionStep.investigate;
    _forgetHints();
    return true;
  }

  /// The evacuee acts on a target. They may change their mind until the warden
  /// has authorized something.
  bool _choose(String? target) {
    if (_step != MissionStep.investigate && _step != MissionStep.authorize) {
      return false;
    }
    if (target == null || !_mission.targets.contains(target)) return false;
    if (!_isInReach(_mission.deviceFor(target))) return false;
    _chosen = target;
    if (Mission.incidentIn(_mission.room) != null) {
      _hacker?.evacueeChose(target, _mission.targets, at: _incidentsDone);
    }
    if (_step == MissionStep.investigate) {
      _step = MissionStep.authorize;
      _forgetHints();
    }
    return true;
  }

  /// The warden authorizes a target. It only counts when the evacuee has acted
  /// on the same one first.
  bool _authorize(String? target) {
    if (_step != MissionStep.authorize || !_mission.accepts(target)) {
      return false;
    }
    final wasFooled = target == _hacker?.message;
    if (target == _chosen && target == _mission.answer) {
      _secure();
      return true;
    }
    if (Mission.incidentIn(_mission.room) == null) {
      // The tutorial and the gate cost nothing, and what the evacuee did there
      // still counts.
      _say(_mission.failure, good: false);
      return true;
    }
    _hacker?.forget();
    if (wasFooled) {
      _say((
        title: fakeMessageTitle,
        text:
            'The hacker sent it, not your partner. Ask each other before you '
            'approve, then act again.',
      ), good: false);
    } else if (target != _chosen) {
      // It must not say which of them, if any, was right.
      _say((
        title: 'You chose differently',
        text:
            'Agree on one target. Then the evacuee acts and the warden '
            'approves.',
      ), good: false);
    } else {
      _wrongIn.update(_mission.room, (n) => n + 1, ifAbsent: () => 1);
      if (canFill(_placeOf(_mission.room))) {
        _smoke.tick(level.wrongChoiceSmoke, _drafty);
      } else {
        _elapsed += outdoorPenalty;
      }
      _say(_mission.failure, good: false);
    }
    // Same evidence, fresh start: both players have to act again.
    _chosen = null;
    _step = MissionStep.investigate;
    _forgetHints();
    if (level.autoHintSeconds != null) _showNextHint();
    return true;
  }

  /// The doors that open besides the shortest way: the corridors of the ground
  /// floor, and with them both staircases and everything upstairs once the next
  /// incident is there. Which stairs to take is for the team to say.
  List<DoorId> _passages(int floor) => [
    for (final door in doors)
      if (level.uses(door) &&
          door.floor <= floor &&
          (door.kind == DoorKind.fire ||
              floor == 1 && door.kind == DoorKind.stairs ||
              cleanRooms.contains(door.to)))
        door.id,
  ];

  void _secure() {
    final room = _mission.room;
    _marks.clear();
    _chosen = null;
    _forgetHints();
    _say(_mission.success, good: true);
    if (Mission.incidentIn(room) != null) {
      _clearedNow = _theft?.clearedBy(_incidentsDone);
    }
    _hacker?.forget();
    if (room == _plan.last) {
      _secured.add(room);
      _openDoors.add(level.hasHacker ? DoorId.mainGate : DoorId.front);
      _step = MissionStep.evacuate;
      return;
    }
    _openDoors.addAll([
      for (final door in routeBetween(
        _placeOf(room),
        _placeOf(_next),
        usable: level.uses,
      )!)
        door.id,
      if (level.hasBlackout) ..._passages(roomById(_placeOf(_next)).floor),
      // Open for now. It locks again when the evacuee gets there.
      if (_next == RoomId.field) DoorId.fieldGate,
    ]);
    if (room == RoomId.lab) _isolated = _mission.answer;
    _secured.add(room);
    if (Mission.incidentIn(room) != null && !level.hasBlackout) {
      _smoke.follow(room);
    }
    _step = MissionStep.secured;
    _securedFor = 0;
  }

  bool _mark(String? id) {
    final device = id == null ? null : deviceById(id);
    if (device == null || device.incident != _mission.room) return false;
    if (_step == MissionStep.secured || _step == MissionStep.evacuate) {
      return false;
    }
    if (device.kind == DeviceKind.accessCard && _cardTaken) return false;
    if (!_marks.remove(device.id)) {
      _marks.add(device.id);
      if (_marks.length > maxMarks) _marks.removeAt(0);
    }
    return true;
  }

  bool _askHint() {
    final limit = level.hintLimit;
    if (_step == MissionStep.secured || _hintLevel >= _mostHints) return false;
    if (limit != null && _hintsAsked >= limit) return false;
    _hintsAsked++;
    _showNextHint();
    return true;
  }

  int get _mostHints => [
    for (final role in PlayerRole.values) _mission.hints(role, _step).length,
  ].reduce(max);

  void _showNextHint() {
    _idle = 0;
    _hintLevel = min(_hintLevel + 1, _mostHints);
  }

  void _forgetHints() {
    _idle = 0;
    _hintLevel = 0;
  }

  void _say(({String title, String text}) news, {required bool good}) {
    _notice = Notice(
      id: ++_noticeId,
      good: good,
      title: news.title,
      text: news.text,
    );
    _clearedNow = null;
  }

  /// The latest news for one player. When a puzzle clears a suspect, only one of
  /// them learns who it is.
  Notice? _noticeFor(PlayerRole role) {
    final cleared = _clearedNow;
    if (cleared == null) return _notice;
    return _notice?.copyWith(
      text: cleared.role == role
          ? 'Your logs clear ${cleared.person}: not the stolen account.'
          : 'Your partner\'s logs clear one of the suspects.',
    );
  }

  void _finish({
    required bool escaped,
    required String headline,
    required String detail,
  }) {
    phase = escaped ? GamePhase.escaped : GamePhase.failed;
    final incidentRooms = [
      for (final room in _plan)
        if (Mission.incidentIn(room) != null) room,
    ];
    final secured = incidentRooms.where(_secured.contains).toList();
    final score = Score.of(
      escaped: escaped,
      incidents: incidentRooms.length,
      wrongByRoom: [for (final room in secured) _wrongIn[room] ?? 0],
      secondsLeft: max(0, level.seconds - _elapsed),
      secondsAllowed: level.seconds,
      air: _air,
    );
    _result = GameResult(
      escaped: escaped,
      headline: headline,
      detail: detail,
      secondsUsed: _elapsed.round(),
      roomsSecured: secured.length,
      wrongChoices: _wrongChoices,
      air: _air.round(),
      score: score.total,
      grade: score.grade,
      scoreParts: [
        ScorePart(
          label: 'Escape',
          points: score.escape,
          outOf: Score.maxEscape,
        ),
        ScorePart(
          label: 'Rooms secured',
          points: score.rooms,
          outOf: Score.maxRooms,
        ),
        ScorePart(
          label: 'Accuracy',
          points: score.accuracy,
          outOf: Score.maxAccuracy,
        ),
        ScorePart(label: 'Speed', points: score.speed, outOf: Score.maxSpeed),
        ScorePart(label: 'Air left', points: score.air, outOf: Score.maxAir),
      ],
      incidents: [
        for (final room in incidentRooms)
          IncidentResult(
            room: room.name,
            threat: Mission.incidentIn(room)!.threat,
            skill: Mission.incidentIn(room)!.skill,
            contained: secured.contains(room),
            wrongChoices: _wrongIn[room] ?? 0,
          ),
      ],
    );
    if (escaped) onEscape?.call(level, _result!);
  }

  /// How many incidents are solved so far.
  int get _incidentsDone =>
      _secured.where((room) => Mission.incidentIn(room) != null).length;

  int get _wrongChoices => _wrongIn.values.fold(0, (sum, n) => sum + n);

  /// Builds what one player may see. The other role's evidence is never read
  /// here, let alone sent.
  GameView viewFor(String token) {
    final seat = _seat(token);
    final partner = _seats.where((other) => other != seat).firstOrNull;
    final running = _isRunning;
    final hints = _mission.hints(seat.role, _step);
    final limit = level.hintLimit;

    EvacueePanel? evacuee;
    WardenPanel? warden;
    if (running && seat.role == PlayerRole.evacuee) {
      evacuee = EvacueePanel(chosen: _chosen);
      if (_mission.room == RoomId.foyer && _cardTaken) {
        evacuee.cardId = _mission.answer;
      }
      if (_step != MissionStep.secured) {
        _mission.addEvacueeClues(
          evacuee,
          (device) =>
              _hasPower(device.room) &&
              canUse(device, _x, _z, floor: _floor, reach: clueReach),
        );
      }
    } else if (running) {
      warden = WardenPanel(targets: _mission.shownTargets);
      _mission.addWardenClues(warden);
      warden.fakeMessage = _hacker?.message;
    }
    if (_mission.room == RoomId.gate) {
      final cleared = _theft?.clearedFor(seat.role, _incidentsDone);
      evacuee
        ?..suspects = _theft?.suspects
        ..cleared = cleared;
      warden
        ?..suspects = _theft?.suspects
        ..cleared = cleared;
    }

    return GameView(
      code: code,
      role: seat.role,
      phase: phase,
      levelName: level.name,
      partnerJoined: partner != null,
      partnerConnected: partner?.connected ?? false,
      rejoinSecondsLeft: phase == GamePhase.paused
          ? max(0, rejoinSeconds - _pausedFor)
          : null,
      lastAction: seat.lastAction,
      clockRunning: _clockRunning,
      secondsLeft: max(0, level.seconds - _elapsed),
      air: _air,
      smokeByRoom: {
        for (final room in level.openRooms)
          if (_smoke.thicknessIn(room) case final thickness when thickness > 0)
            room.name: thickness,
      },
      openDoors: [for (final door in _openDoors) door.name],
      evacueeX: _x,
      evacueeZ: _z,
      evacueeFloor: _floor,
      evacueeYaw: _yaw,
      correctionId: _correctionId,
      mission: _mission.room.name,
      step: _step,
      heading: switch (_step) {
        MissionStep.secured => _placeOf(_next),
        MissionStep.evacuate => level.exitRoom,
        _ => _placeOf(_mission.room),
      }.name,
      objective: !running
          ? ''
          : _step == MissionStep.secured
          ? _moveOn(seat.role, _next)
          // With two floors, the way is worth saying until they are there.
          : level.hasBlackout &&
                _step == MissionStep.investigate &&
                _evacueeRoom != _placeOf(_mission.room) &&
                _mission.room != RoomId.foyer
          ? _moveOn(seat.role, _mission.room)
          : _mission.objective(seat.role, _step),
      hint: running && _hintLevel > 0 && hints.isNotEmpty
          ? hints[min(_hintLevel, hints.length) - 1]
          : null,
      hintsLeft: limit == null ? null : limit - _hintsAsked,
      roomsSecured: _incidentsDone,
      wrongChoices: _wrongChoices,
      marks: [..._marks],
      cardTaken: _cardTaken,
      isolatedComputer: _isolated,
      poweredZone: _zone?.name,
      powerIn: _powerIn > 0 ? _powerIn : null,
      stairs: _stairs?.name,
      notice: _noticeFor(seat.role),
      messages: [
        for (final message in _messages)
          ChatMessage(
            id: message.id,
            mine: message.from == token,
            text: message.text,
          ),
      ],
      result: _result,
      evacuee: evacuee,
      warden: warden,
    );
  }

  /// The incident after this one.
  RoomId get _next => _plan[_plan.indexOf(_mission.room) + 1];

  /// The room where the evacuee works on an incident.
  static RoomId _placeOf(RoomId incident) => devicesFor(incident).first.room;

  String _moveOn(PlayerRole role, RoomId incident) {
    final evacuee = role == PlayerRole.evacuee;
    final floor = roomById(_placeOf(incident)).floor;
    if (floor != _floor) {
      final way = floor == 1
          ? 'up to the first floor'
          : 'down to the main hall';
      final stairs = _stairs?.label;
      if (stairs == null) {
        return evacuee
            ? 'Go $way. Ask your warden which stairs are safe.'
            : 'Choose the stairs without smoke for your partner.';
      }
      return evacuee
          ? 'Take the $stairs $way.'
          : 'Guide your partner to the $stairs, and $way.';
    }
    if (incident == RoomId.yard) {
      return evacuee
          ? 'Run back to the front doors in the main hall.'
          : 'Bring your partner back to the front doors.';
    }
    if (incident == RoomId.field) {
      return evacuee
          ? 'Run through the gate to the sports field.'
          : 'The gate to the field is open. Send your partner through.';
    }
    if (incident == RoomId.gate) {
      return evacuee
          ? 'Run across the field to the main gate.'
          : 'Send your partner across the field to the main gate.';
    }
    final place = _placeOf(incident);
    final alert = alertIn(incident);
    if (evacuee && alert != null) return '$alert. Go to the ${place.label}.';
    if (level.hasBlackout) {
      return evacuee
          ? 'Go to the ${place.label}.'
          : 'Your partner is on the way to the ${place.label}. Give it light.';
    }
    return evacuee
        ? 'The way is open. Go to the ${place.label}.'
        : 'The way to the ${place.label} is open. Guide your partner there.';
  }

  RoomId get _evacueeRoom => roomAt(_x, _z, _floor) ?? RoomId.foyer;

  bool _isInReach(Device device) =>
      _hasPower(device.room) &&
      canUse(device, _x, _z, floor: _floor, reach: deviceReachLimit);

  _Seat _seat(String token) => _seats.firstWhere(
    (seat) => seat.token == token,
    orElse: () => throw GameException(message: 'You are not in this room.'),
  );

  static PlayerRole _other(PlayerRole role) =>
      role == PlayerRole.evacuee ? PlayerRole.warden : PlayerRole.evacuee;
}
