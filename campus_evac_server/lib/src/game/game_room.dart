import 'dart:math';

import 'package:campus_evac_shared/campus_evac_shared.dart';

import '../generated/protocol.dart';
import 'puzzles.dart';

/// How long a game lasts.
const double gameSeconds = 420;

/// How much closer a wrong answer brings the smoke.
const double wrongAnswerSmokeSeconds = 40;

/// How long a dropped player has to come back.
const double rejoinSeconds = 10;

class _Seat {
  _Seat(this.token, this.role);
  final String token;
  PlayerRole role;
  bool connected = false;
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

  late GamePhase phase;
  late double _elapsed;
  late double _smokePenalty;
  late double _pausedFor;
  late double _air;
  late double _x;
  late double _z;
  late double _yaw;

  /// Metres the evacuee may still walk. It only refills as time passes, so
  /// sending many small moves gains nothing.
  late double _moveBudget;
  late int _solved;
  late int _wrong;
  late Set<DoorId> _openDoors;
  Puzzle? _puzzle;
  GameResult? _result;
  String? _message;
  bool _messageGood = true;
  int _messageId = 0;
  int _correctionId = 0;

  void _reset() {
    phase = GamePhase.lobby;
    _elapsed = 0;
    _smokePenalty = 0;
    _pausedFor = 0;
    _air = fullAir;
    _x = spawnX;
    _z = spawnZ;
    _yaw = 0;
    _moveBudget = walkSpeed * 0.5;
    _solved = 0;
    _wrong = 0;
    _openDoors = {DoorId.foyerLibrary};
    _puzzle = Puzzle.create(puzzleOrder.first, _random);
    _result = null;
    _message = null;
    _correctionId++;
  }

  bool get isFull => _seats.length == 2;
  bool get isEmpty => !_seats.any((seat) => seat.connected);

  /// The current answer, for tests only. Views never include it.
  String? get answerForTesting => _puzzle?.answerId;

  /// The first player takes [preferred]; the second gets the other role.
  void addSeat(String token, {PlayerRole preferred = PlayerRole.evacuee}) {
    if (isFull) {
      throw GameException(message: 'That room already has 2 players.');
    }
    final role = _seats.isEmpty ? preferred : _other(_seats.single.role);
    _seats.add(_Seat(token, role));
  }

  void connect(String token) {
    _seat(token).connected = true;
    if (phase == GamePhase.paused && _everyoneHere) phase = GamePhase.playing;
  }

  bool get _everyoneHere => isFull && _seats.every((seat) => seat.connected);

  void disconnect(String token) {
    _seat(token).connected = false;
    if (phase == GamePhase.playing) {
      phase = GamePhase.paused;
      _pausedFor = 0;
    }
  }

  /// Moves the game forward by [seconds].
  void tick(double seconds) {
    if (phase == GamePhase.paused) {
      _pausedFor += seconds;
      if (_pausedFor >= rejoinSeconds) {
        _finish(escaped: false, headline: 'Your partner lost connection');
      }
      return;
    }
    if (phase != GamePhase.playing) return;

    _elapsed += seconds;
    _moveBudget = min(
      _moveBudget + seconds * walkSpeed * 1.3,
      walkSpeed * 1.5,
    );
    _air = airAfter(_air, _smokeIn(_evacueeRoom), seconds);
    if (_air <= 0) {
      _finish(escaped: false, headline: 'The evacuee ran out of air');
    } else if (_elapsed >= gameSeconds) {
      _finish(escaped: false, headline: 'Time ran out');
    }
  }

  /// Applies one player action. Anything not allowed is ignored.
  void handle(String token, PlayerInput input) {
    final seat = _seat(token);
    switch (input.type) {
      case InputType.start:
        if (phase == GamePhase.lobby && _everyoneHere) {
          phase = GamePhase.playing;
          _say('Get to the library. The first door is open.', good: true);
        }
      case InputType.swapRoles:
        if (phase == GamePhase.lobby) {
          for (final seat in _seats) {
            seat.role = _other(seat.role);
          }
        }
      case InputType.playAgain:
        if (phase == GamePhase.escaped || phase == GamePhase.failed) _reset();
      case InputType.move:
        if (seat.role == PlayerRole.evacuee) _move(input);
      case InputType.answer:
        if (seat.role == PlayerRole.evacuee) _answer(input.optionId);
    }
  }

  void _move(PlayerInput input) {
    if (phase != GamePhase.playing) return;
    final x = input.x;
    final z = input.z;
    final yaw = input.yaw;
    if (yaw != null && yaw.isFinite) _yaw = yaw;
    if (x == null || z == null) return;

    final dx = x - _x;
    final dz = z - _z;
    final distance = sqrt(dx * dx + dz * dz);
    if (distance < 0.001) return;

    // Walk the server's own copy toward the reported spot. If it cannot get
    // there, the app moved too fast or through something solid.
    var allowed = false;
    if (distance.isFinite && distance <= _moveBudget) {
      final reached = slideMove(_x, _z, dx, dz, _openDoors);
      final missX = reached.x - x;
      final missZ = reached.z - z;
      allowed =
          missX * missX + missZ * missZ < 0.3 * 0.3 &&
          canStand(x, z, _openDoors);
    }
    if (!allowed) {
      _correctionId++;
      return;
    }
    _moveBudget -= distance;
    _x = x;
    _z = z;
    if (_puzzle == null && isAtAssemblyPoint(_x, _z)) {
      _finish(escaped: true, headline: 'You both made it out');
    }
  }

  void _answer(String? optionId) {
    final puzzle = _puzzle;
    if (phase != GamePhase.playing || puzzle == null || optionId == null) {
      return;
    }
    if (!_atTerminal || !puzzle.optionIds.contains(optionId)) return;

    if (optionId != puzzle.answerId) {
      _wrong++;
      _smokePenalty += wrongAnswerSmokeSeconds;
      // Fresh clues, so a pair cannot get through by trying every option.
      _puzzle = Puzzle.create(puzzle.room, _random);
      _say(
        'Wrong choice. The smoke is moving faster and the hacker has changed '
        'the data. Compare your screens again.',
        good: false,
      );
      return;
    }

    _openDoors.add(terminalIn(puzzle.room)!.opens);
    _solved++;
    _puzzle = _solved < puzzleOrder.length
        ? Puzzle.create(puzzleOrder[_solved], _random)
        : null;
    _say(puzzle.lesson, good: true);
  }

  void _say(String text, {required bool good}) {
    _message = text;
    _messageGood = good;
    _messageId++;
  }

  void _finish({required bool escaped, required String headline}) {
    phase = escaped ? GamePhase.escaped : GamePhase.failed;
    final secondsLeft = max(0.0, gameSeconds - _elapsed);
    final score = escaped
        ? max(
            100,
            (500 + secondsLeft * 2 + _air * 2).round() - _wrong * 100,
          )
        : _solved * 100;
    _result = GameResult(
      escaped: escaped,
      headline: headline,
      secondsUsed: _elapsed.round(),
      puzzlesSolved: _solved,
      wrongAnswers: _wrong,
      score: score,
      grade: !escaped
          ? 'Try again'
          : score >= 1100
          ? 'S'
          : score >= 900
          ? 'A'
          : score >= 650
          ? 'B'
          : 'C',
    );
  }

  /// Builds what one player may see. The other role's clues are never read
  /// here, let alone sent.
  GameView viewFor(String token) {
    final seat = _seat(token);
    final partner = _seats.where((other) => other != seat).firstOrNull;
    final running = phase == GamePhase.playing || phase == GamePhase.paused;
    final puzzle = running ? _puzzle : null;

    EvacueePanel? evacuee;
    WardenPanel? warden;
    if (running && seat.role == PlayerRole.evacuee) {
      evacuee = EvacueePanel(
        smokeHere: _smokeIn(_evacueeRoom),
        atTerminal: _atTerminal,
      );
      if (_atTerminal) puzzle?.addEvacueeClues(evacuee);
    } else if (running) {
      warden = WardenPanel(
        smokeByRoom: {
          for (final room in RoomId.values) room.name: _smokeIn(room),
        },
      );
      puzzle?.addWardenClues(warden);
    }

    return GameView(
      code: code,
      role: seat.role,
      phase: phase,
      partnerJoined: partner != null,
      partnerConnected: partner?.connected ?? false,
      secondsLeft: max(0, gameSeconds - _elapsed),
      rejoinSecondsLeft: phase == GamePhase.paused
          ? max(0, rejoinSeconds - _pausedFor)
          : null,
      air: _air,
      openDoors: [for (final door in _openDoors) door.name],
      evacueeX: _x,
      evacueeZ: _z,
      evacueeYaw: _yaw,
      correctionId: _correctionId,
      puzzleRoom: puzzle?.room.name,
      puzzlesSolved: _solved,
      wrongAnswers: _wrong,
      messageId: _messageId,
      message: _message,
      messageGood: _messageGood,
      result: _result,
      evacuee: evacuee,
      warden: warden,
    );
  }

  RoomId get _evacueeRoom => roomAt(_x, _z) ?? RoomId.foyer;

  bool get _atTerminal {
    final puzzle = _puzzle;
    return puzzle != null &&
        _evacueeRoom == puzzle.room &&
        isAtTerminal(puzzle.room, _x, _z);
  }

  double _smokeIn(RoomId room) => smokeIn(room, _elapsed + _smokePenalty);

  _Seat _seat(String token) => _seats.firstWhere(
    (seat) => seat.token == token,
    orElse: () => throw GameException(message: 'You are not in this room.'),
  );

  static PlayerRole _other(PlayerRole role) =>
      role == PlayerRole.evacuee ? PlayerRole.warden : PlayerRole.evacuee;
}
