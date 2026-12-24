/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:campus_evac_client/src/protocol/protocol.dart' as _iec0wnde;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import '../../game/models/chat_message.dart' as _iueeey10;
import '../../game/models/evacuee_panel.dart' as _iejjigvo;
import '../../game/models/game_phase.dart' as _imfzrg85;
import '../../game/models/game_result.dart' as _idq4jgwe;
import '../../game/models/mission_step.dart' as _ijsz7s2r;
import '../../game/models/notice.dart' as _i2i602nm;
import '../../game/models/player_role.dart' as _iszs66pu;
import '../../game/models/warden_panel.dart' as _is0tvnyu;

/// What one player is allowed to know right now. Built separately for each
/// role: exactly one of [evacuee] and [warden] is set while a game runs.
/// Everything else in here is the same for both players and holds no clues.
abstract class GameView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  GameView._({
    required this.code,
    required this.role,
    required this.phase,
    required this.levelName,
    required this.partnerJoined,
    required this.partnerConnected,
    this.rejoinSecondsLeft,
    required this.lastAction,
    required this.clockRunning,
    required this.secondsLeft,
    required this.air,
    required this.smokeByRoom,
    required this.openDoors,
    required this.evacueeX,
    required this.evacueeZ,
    required this.evacueeFloor,
    required this.evacueeYaw,
    required this.correctionId,
    required this.mission,
    required this.step,
    required this.heading,
    required this.objective,
    this.hint,
    this.hintsLeft,
    required this.roomsSecured,
    required this.wrongChoices,
    required this.marks,
    required this.cardTaken,
    this.isolatedComputer,
    this.poweredZone,
    this.powerIn,
    this.stairs,
    this.notice,
    required this.messages,
    this.result,
    this.evacuee,
    this.warden,
  });

  factory GameView({
    required String code,
    required _iszs66pu.PlayerRole role,
    required _imfzrg85.GamePhase phase,
    required String levelName,
    required bool partnerJoined,
    required bool partnerConnected,
    double? rejoinSecondsLeft,
    required int lastAction,
    required bool clockRunning,
    required double secondsLeft,
    required double air,
    required Map<String, double> smokeByRoom,
    required List<String> openDoors,
    required double evacueeX,
    required double evacueeZ,
    required int evacueeFloor,
    required double evacueeYaw,
    required int correctionId,
    required String mission,
    required _ijsz7s2r.MissionStep step,
    required String heading,
    required String objective,
    String? hint,
    int? hintsLeft,
    required int roomsSecured,
    required int wrongChoices,
    required List<String> marks,
    required bool cardTaken,
    String? isolatedComputer,
    String? poweredZone,
    double? powerIn,
    String? stairs,
    _i2i602nm.Notice? notice,
    required List<_iueeey10.ChatMessage> messages,
    _idq4jgwe.GameResult? result,
    _iejjigvo.EvacueePanel? evacuee,
    _is0tvnyu.WardenPanel? warden,
  }) = _GameViewImpl;

  factory GameView.fromJson(Map<String, dynamic> jsonSerialization) {
    return GameView(
      code: jsonSerialization['code'] as String,
      role: _iszs66pu.PlayerRole.fromJson(
        (jsonSerialization['role'] as String),
      ),
      phase: _imfzrg85.GamePhase.fromJson(
        (jsonSerialization['phase'] as String),
      ),
      levelName: jsonSerialization['levelName'] as String,
      partnerJoined: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['partnerJoined'],
      ),
      partnerConnected: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['partnerConnected'],
      ),
      rejoinSecondsLeft: (jsonSerialization['rejoinSecondsLeft'] as num?)
          ?.toDouble(),
      lastAction: jsonSerialization['lastAction'] as int,
      clockRunning: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['clockRunning'],
      ),
      secondsLeft: (jsonSerialization['secondsLeft'] as num).toDouble(),
      air: (jsonSerialization['air'] as num).toDouble(),
      smokeByRoom: _iec0wnde.Protocol().deserialize<Map<String, double>>(
        jsonSerialization['smokeByRoom'],
      ),
      openDoors: _iec0wnde.Protocol().deserialize<List<String>>(
        jsonSerialization['openDoors'],
      ),
      evacueeX: (jsonSerialization['evacueeX'] as num).toDouble(),
      evacueeZ: (jsonSerialization['evacueeZ'] as num).toDouble(),
      evacueeFloor: jsonSerialization['evacueeFloor'] as int,
      evacueeYaw: (jsonSerialization['evacueeYaw'] as num).toDouble(),
      correctionId: jsonSerialization['correctionId'] as int,
      mission: jsonSerialization['mission'] as String,
      step: _ijsz7s2r.MissionStep.fromJson(
        (jsonSerialization['step'] as String),
      ),
      heading: jsonSerialization['heading'] as String,
      objective: jsonSerialization['objective'] as String,
      hint: jsonSerialization['hint'] as String?,
      hintsLeft: jsonSerialization['hintsLeft'] as int?,
      roomsSecured: jsonSerialization['roomsSecured'] as int,
      wrongChoices: jsonSerialization['wrongChoices'] as int,
      marks: _iec0wnde.Protocol().deserialize<List<String>>(
        jsonSerialization['marks'],
      ),
      cardTaken: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['cardTaken'],
      ),
      isolatedComputer: jsonSerialization['isolatedComputer'] as String?,
      poweredZone: jsonSerialization['poweredZone'] as String?,
      powerIn: (jsonSerialization['powerIn'] as num?)?.toDouble(),
      stairs: jsonSerialization['stairs'] as String?,
      notice: jsonSerialization['notice'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<_i2i602nm.Notice>(
              jsonSerialization['notice'],
            ),
      messages: _iec0wnde.Protocol().deserialize<List<_iueeey10.ChatMessage>>(
        jsonSerialization['messages'],
      ),
      result: jsonSerialization['result'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<_idq4jgwe.GameResult>(
              jsonSerialization['result'],
            ),
      evacuee: jsonSerialization['evacuee'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<_iejjigvo.EvacueePanel>(
              jsonSerialization['evacuee'],
            ),
      warden: jsonSerialization['warden'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<_is0tvnyu.WardenPanel>(
              jsonSerialization['warden'],
            ),
    );
  }

  String code;

  _iszs66pu.PlayerRole role;

  _imfzrg85.GamePhase phase;

  /// The name of the level, set in the lobby.
  String levelName;

  bool partnerJoined;

  bool partnerConnected;

  double? rejoinSecondsLeft;

  /// The number of this player's last action, so a reloaded page can go on
  /// counting from there.
  int lastAction;

  /// False during the tutorial, which has no time limit.
  bool clockRunning;

  double secondsLeft;

  double air;

  /// Only the rooms that have any.
  Map<String, double> smokeByRoom;

  List<String> openDoors;

  double evacueeX;

  double evacueeZ;

  /// 0 on the ground, 1 upstairs.
  int evacueeFloor;

  double evacueeYaw;

  /// Goes up when the server moves the evacuee, so the app knows to jump there.
  int correctionId;

  /// The place whose incident is active.
  String mission;

  _ijsz7s2r.MissionStep step;

  /// The room the evacuee has to get to.
  String heading;

  /// What this player should do next.
  String objective;

  String? hint;

  /// Hints the team may still ask for, or null when there is no limit.
  int? hintsLeft;

  int roomsSecured;

  int wrongChoices;

  /// Devices the warden has marked for the evacuee, oldest first.
  List<String> marks;

  bool cardTaken;

  /// The computer that was cut off the network, once the lab is secured.
  String? isolatedComputer;

  /// The part of the school with power, on levels with a blackout.
  String? poweredZone;

  /// Seconds until it has power.
  double? powerIn;

  /// The staircase the warden sends the evacuee to, once they have chosen.
  String? stairs;

  _i2i602nm.Notice? notice;

  /// The last things the players wrote to each other, oldest first.
  List<_iueeey10.ChatMessage> messages;

  _idq4jgwe.GameResult? result;

  _iejjigvo.EvacueePanel? evacuee;

  _is0tvnyu.WardenPanel? warden;

  /// Returns a shallow copy of this [GameView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  GameView copyWith({
    String? code,
    _iszs66pu.PlayerRole? role,
    _imfzrg85.GamePhase? phase,
    String? levelName,
    bool? partnerJoined,
    bool? partnerConnected,
    double? rejoinSecondsLeft,
    int? lastAction,
    bool? clockRunning,
    double? secondsLeft,
    double? air,
    Map<String, double>? smokeByRoom,
    List<String>? openDoors,
    double? evacueeX,
    double? evacueeZ,
    int? evacueeFloor,
    double? evacueeYaw,
    int? correctionId,
    String? mission,
    _ijsz7s2r.MissionStep? step,
    String? heading,
    String? objective,
    String? hint,
    int? hintsLeft,
    int? roomsSecured,
    int? wrongChoices,
    List<String>? marks,
    bool? cardTaken,
    String? isolatedComputer,
    String? poweredZone,
    double? powerIn,
    String? stairs,
    _i2i602nm.Notice? notice = const _UndefinedGameView$notice(),
    List<_iueeey10.ChatMessage>? messages,
    _idq4jgwe.GameResult? result = const _UndefinedGameView$result(),
    _iejjigvo.EvacueePanel? evacuee = const _UndefinedGameView$evacuee(),
    _is0tvnyu.WardenPanel? warden = const _UndefinedGameView$warden(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'GameView',
      'code': code,
      'role': role.toJson(),
      'phase': phase.toJson(),
      'levelName': levelName,
      'partnerJoined': partnerJoined,
      'partnerConnected': partnerConnected,
      if (rejoinSecondsLeft != null) 'rejoinSecondsLeft': rejoinSecondsLeft,
      'lastAction': lastAction,
      'clockRunning': clockRunning,
      'secondsLeft': secondsLeft,
      'air': air,
      'smokeByRoom': smokeByRoom.toJson(),
      'openDoors': openDoors.toJson(),
      'evacueeX': evacueeX,
      'evacueeZ': evacueeZ,
      'evacueeFloor': evacueeFloor,
      'evacueeYaw': evacueeYaw,
      'correctionId': correctionId,
      'mission': mission,
      'step': step.toJson(),
      'heading': heading,
      'objective': objective,
      if (hint != null) 'hint': hint,
      if (hintsLeft != null) 'hintsLeft': hintsLeft,
      'roomsSecured': roomsSecured,
      'wrongChoices': wrongChoices,
      'marks': marks.toJson(),
      'cardTaken': cardTaken,
      if (isolatedComputer != null) 'isolatedComputer': isolatedComputer,
      if (poweredZone != null) 'poweredZone': poweredZone,
      if (powerIn != null) 'powerIn': powerIn,
      if (stairs != null) 'stairs': stairs,
      if (notice != null) 'notice': notice?.toJson(),
      'messages': messages.toJson(valueToJson: (v) => v.toJson()),
      if (result != null) 'result': result?.toJson(),
      if (evacuee != null) 'evacuee': evacuee?.toJson(),
      if (warden != null) 'warden': warden?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'GameView',
      'code': code,
      'role': role.toJson(),
      'phase': phase.toJson(),
      'levelName': levelName,
      'partnerJoined': partnerJoined,
      'partnerConnected': partnerConnected,
      if (rejoinSecondsLeft != null) 'rejoinSecondsLeft': rejoinSecondsLeft,
      'lastAction': lastAction,
      'clockRunning': clockRunning,
      'secondsLeft': secondsLeft,
      'air': air,
      'smokeByRoom': smokeByRoom.toJson(),
      'openDoors': openDoors.toJson(),
      'evacueeX': evacueeX,
      'evacueeZ': evacueeZ,
      'evacueeFloor': evacueeFloor,
      'evacueeYaw': evacueeYaw,
      'correctionId': correctionId,
      'mission': mission,
      'step': step.toJson(),
      'heading': heading,
      'objective': objective,
      if (hint != null) 'hint': hint,
      if (hintsLeft != null) 'hintsLeft': hintsLeft,
      'roomsSecured': roomsSecured,
      'wrongChoices': wrongChoices,
      'marks': marks.toJson(),
      'cardTaken': cardTaken,
      if (isolatedComputer != null) 'isolatedComputer': isolatedComputer,
      if (poweredZone != null) 'poweredZone': poweredZone,
      if (powerIn != null) 'powerIn': powerIn,
      if (stairs != null) 'stairs': stairs,
      if (notice != null) 'notice': notice?.toJsonForProtocol(),
      'messages': messages.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (result != null) 'result': result?.toJsonForProtocol(),
      if (evacuee != null) 'evacuee': evacuee?.toJsonForProtocol(),
      if (warden != null) 'warden': warden?.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedGameView$notice extends _isc.UndefinedSentinel
    implements _i2i602nm.Notice {
  const _UndefinedGameView$notice();
}

class _UndefinedGameView$result extends _isc.UndefinedSentinel
    implements _idq4jgwe.GameResult {
  const _UndefinedGameView$result();
}

class _UndefinedGameView$evacuee extends _isc.UndefinedSentinel
    implements _iejjigvo.EvacueePanel {
  const _UndefinedGameView$evacuee();
}

class _UndefinedGameView$warden extends _isc.UndefinedSentinel
    implements _is0tvnyu.WardenPanel {
  const _UndefinedGameView$warden();
}

class _GameViewImpl extends GameView {
  _GameViewImpl({
    required String code,
    required _iszs66pu.PlayerRole role,
    required _imfzrg85.GamePhase phase,
    required String levelName,
    required bool partnerJoined,
    required bool partnerConnected,
    double? rejoinSecondsLeft,
    required int lastAction,
    required bool clockRunning,
    required double secondsLeft,
    required double air,
    required Map<String, double> smokeByRoom,
    required List<String> openDoors,
    required double evacueeX,
    required double evacueeZ,
    required int evacueeFloor,
    required double evacueeYaw,
    required int correctionId,
    required String mission,
    required _ijsz7s2r.MissionStep step,
    required String heading,
    required String objective,
    String? hint,
    int? hintsLeft,
    required int roomsSecured,
    required int wrongChoices,
    required List<String> marks,
    required bool cardTaken,
    String? isolatedComputer,
    String? poweredZone,
    double? powerIn,
    String? stairs,
    _i2i602nm.Notice? notice,
    required List<_iueeey10.ChatMessage> messages,
    _idq4jgwe.GameResult? result,
    _iejjigvo.EvacueePanel? evacuee,
    _is0tvnyu.WardenPanel? warden,
  }) : super._(
         code: code,
         role: role,
         phase: phase,
         levelName: levelName,
         partnerJoined: partnerJoined,
         partnerConnected: partnerConnected,
         rejoinSecondsLeft: rejoinSecondsLeft,
         lastAction: lastAction,
         clockRunning: clockRunning,
         secondsLeft: secondsLeft,
         air: air,
         smokeByRoom: smokeByRoom,
         openDoors: openDoors,
         evacueeX: evacueeX,
         evacueeZ: evacueeZ,
         evacueeFloor: evacueeFloor,
         evacueeYaw: evacueeYaw,
         correctionId: correctionId,
         mission: mission,
         step: step,
         heading: heading,
         objective: objective,
         hint: hint,
         hintsLeft: hintsLeft,
         roomsSecured: roomsSecured,
         wrongChoices: wrongChoices,
         marks: marks,
         cardTaken: cardTaken,
         isolatedComputer: isolatedComputer,
         poweredZone: poweredZone,
         powerIn: powerIn,
         stairs: stairs,
         notice: notice,
         messages: messages,
         result: result,
         evacuee: evacuee,
         warden: warden,
       );

  /// Returns a shallow copy of this [GameView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  GameView copyWith({
    String? code,
    _iszs66pu.PlayerRole? role,
    _imfzrg85.GamePhase? phase,
    String? levelName,
    bool? partnerJoined,
    bool? partnerConnected,
    Object? rejoinSecondsLeft = _Undefined,
    int? lastAction,
    bool? clockRunning,
    double? secondsLeft,
    double? air,
    Map<String, double>? smokeByRoom,
    List<String>? openDoors,
    double? evacueeX,
    double? evacueeZ,
    int? evacueeFloor,
    double? evacueeYaw,
    int? correctionId,
    String? mission,
    _ijsz7s2r.MissionStep? step,
    String? heading,
    String? objective,
    Object? hint = _Undefined,
    Object? hintsLeft = _Undefined,
    int? roomsSecured,
    int? wrongChoices,
    List<String>? marks,
    bool? cardTaken,
    Object? isolatedComputer = _Undefined,
    Object? poweredZone = _Undefined,
    Object? powerIn = _Undefined,
    Object? stairs = _Undefined,
    _i2i602nm.Notice? notice = const _UndefinedGameView$notice(),
    List<_iueeey10.ChatMessage>? messages,
    _idq4jgwe.GameResult? result = const _UndefinedGameView$result(),
    _iejjigvo.EvacueePanel? evacuee = const _UndefinedGameView$evacuee(),
    _is0tvnyu.WardenPanel? warden = const _UndefinedGameView$warden(),
  }) {
    return GameView(
      code: code ?? this.code,
      role: role ?? this.role,
      phase: phase ?? this.phase,
      levelName: levelName ?? this.levelName,
      partnerJoined: partnerJoined ?? this.partnerJoined,
      partnerConnected: partnerConnected ?? this.partnerConnected,
      rejoinSecondsLeft: rejoinSecondsLeft is double?
          ? rejoinSecondsLeft
          : this.rejoinSecondsLeft,
      lastAction: lastAction ?? this.lastAction,
      clockRunning: clockRunning ?? this.clockRunning,
      secondsLeft: secondsLeft ?? this.secondsLeft,
      air: air ?? this.air,
      smokeByRoom:
          smokeByRoom ??
          this.smokeByRoom.map(
            (
              key0,
              value0,
            ) => MapEntry(
              key0,
              value0,
            ),
          ),
      openDoors: openDoors ?? this.openDoors.map((e0) => e0).toList(),
      evacueeX: evacueeX ?? this.evacueeX,
      evacueeZ: evacueeZ ?? this.evacueeZ,
      evacueeFloor: evacueeFloor ?? this.evacueeFloor,
      evacueeYaw: evacueeYaw ?? this.evacueeYaw,
      correctionId: correctionId ?? this.correctionId,
      mission: mission ?? this.mission,
      step: step ?? this.step,
      heading: heading ?? this.heading,
      objective: objective ?? this.objective,
      hint: hint is String? ? hint : this.hint,
      hintsLeft: hintsLeft is int? ? hintsLeft : this.hintsLeft,
      roomsSecured: roomsSecured ?? this.roomsSecured,
      wrongChoices: wrongChoices ?? this.wrongChoices,
      marks: marks ?? this.marks.map((e0) => e0).toList(),
      cardTaken: cardTaken ?? this.cardTaken,
      isolatedComputer: isolatedComputer is String?
          ? isolatedComputer
          : this.isolatedComputer,
      poweredZone: poweredZone is String? ? poweredZone : this.poweredZone,
      powerIn: powerIn is double? ? powerIn : this.powerIn,
      stairs: stairs is String? ? stairs : this.stairs,
      notice: notice is _isc.UndefinedSentinel
          ? this.notice?.copyWith()
          : notice,
      messages: messages ?? this.messages.map((e0) => e0.copyWith()).toList(),
      result: result is _isc.UndefinedSentinel
          ? this.result?.copyWith()
          : result,
      evacuee: evacuee is _isc.UndefinedSentinel
          ? this.evacuee?.copyWith()
          : evacuee,
      warden: warden is _isc.UndefinedSentinel
          ? this.warden?.copyWith()
          : warden,
    );
  }
}
