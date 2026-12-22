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
import '../../game/models/evacuee_panel.dart' as _iejjigvo;
import '../../game/models/game_phase.dart' as _imfzrg85;
import '../../game/models/game_result.dart' as _idq4jgwe;
import '../../game/models/player_role.dart' as _iszs66pu;
import '../../game/models/warden_panel.dart' as _is0tvnyu;

/// What one player is allowed to know right now. Built separately for each
/// role: exactly one of [evacuee] and [warden] is set while a game runs.
abstract class GameView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  GameView._({
    required this.code,
    required this.role,
    required this.phase,
    required this.partnerJoined,
    required this.partnerConnected,
    required this.secondsLeft,
    this.rejoinSecondsLeft,
    required this.air,
    required this.openDoors,
    required this.evacueeX,
    required this.evacueeZ,
    required this.evacueeYaw,
    required this.correctionId,
    this.puzzleRoom,
    required this.puzzlesSolved,
    required this.wrongAnswers,
    required this.messageId,
    this.message,
    required this.messageGood,
    this.result,
    this.evacuee,
    this.warden,
  });

  factory GameView({
    required String code,
    required _iszs66pu.PlayerRole role,
    required _imfzrg85.GamePhase phase,
    required bool partnerJoined,
    required bool partnerConnected,
    required double secondsLeft,
    double? rejoinSecondsLeft,
    required double air,
    required List<String> openDoors,
    required double evacueeX,
    required double evacueeZ,
    required double evacueeYaw,
    required int correctionId,
    String? puzzleRoom,
    required int puzzlesSolved,
    required int wrongAnswers,
    required int messageId,
    String? message,
    required bool messageGood,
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
      partnerJoined: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['partnerJoined'],
      ),
      partnerConnected: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['partnerConnected'],
      ),
      secondsLeft: (jsonSerialization['secondsLeft'] as num).toDouble(),
      rejoinSecondsLeft: (jsonSerialization['rejoinSecondsLeft'] as num?)
          ?.toDouble(),
      air: (jsonSerialization['air'] as num).toDouble(),
      openDoors: _iec0wnde.Protocol().deserialize<List<String>>(
        jsonSerialization['openDoors'],
      ),
      evacueeX: (jsonSerialization['evacueeX'] as num).toDouble(),
      evacueeZ: (jsonSerialization['evacueeZ'] as num).toDouble(),
      evacueeYaw: (jsonSerialization['evacueeYaw'] as num).toDouble(),
      correctionId: jsonSerialization['correctionId'] as int,
      puzzleRoom: jsonSerialization['puzzleRoom'] as String?,
      puzzlesSolved: jsonSerialization['puzzlesSolved'] as int,
      wrongAnswers: jsonSerialization['wrongAnswers'] as int,
      messageId: jsonSerialization['messageId'] as int,
      message: jsonSerialization['message'] as String?,
      messageGood: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['messageGood'],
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

  bool partnerJoined;

  bool partnerConnected;

  double secondsLeft;

  double? rejoinSecondsLeft;

  double air;

  List<String> openDoors;

  double evacueeX;

  double evacueeZ;

  double evacueeYaw;

  /// Goes up when the server moves the evacuee, so the app knows to jump there.
  int correctionId;

  /// The room whose puzzle is next, or null when only the escape is left.
  String? puzzleRoom;

  int puzzlesSolved;

  int wrongAnswers;

  int messageId;

  String? message;

  bool messageGood;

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
    bool? partnerJoined,
    bool? partnerConnected,
    double? secondsLeft,
    double? rejoinSecondsLeft,
    double? air,
    List<String>? openDoors,
    double? evacueeX,
    double? evacueeZ,
    double? evacueeYaw,
    int? correctionId,
    String? puzzleRoom,
    int? puzzlesSolved,
    int? wrongAnswers,
    int? messageId,
    String? message,
    bool? messageGood,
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
      'partnerJoined': partnerJoined,
      'partnerConnected': partnerConnected,
      'secondsLeft': secondsLeft,
      if (rejoinSecondsLeft != null) 'rejoinSecondsLeft': rejoinSecondsLeft,
      'air': air,
      'openDoors': openDoors.toJson(),
      'evacueeX': evacueeX,
      'evacueeZ': evacueeZ,
      'evacueeYaw': evacueeYaw,
      'correctionId': correctionId,
      if (puzzleRoom != null) 'puzzleRoom': puzzleRoom,
      'puzzlesSolved': puzzlesSolved,
      'wrongAnswers': wrongAnswers,
      'messageId': messageId,
      if (message != null) 'message': message,
      'messageGood': messageGood,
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
      'partnerJoined': partnerJoined,
      'partnerConnected': partnerConnected,
      'secondsLeft': secondsLeft,
      if (rejoinSecondsLeft != null) 'rejoinSecondsLeft': rejoinSecondsLeft,
      'air': air,
      'openDoors': openDoors.toJson(),
      'evacueeX': evacueeX,
      'evacueeZ': evacueeZ,
      'evacueeYaw': evacueeYaw,
      'correctionId': correctionId,
      if (puzzleRoom != null) 'puzzleRoom': puzzleRoom,
      'puzzlesSolved': puzzlesSolved,
      'wrongAnswers': wrongAnswers,
      'messageId': messageId,
      if (message != null) 'message': message,
      'messageGood': messageGood,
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
    required bool partnerJoined,
    required bool partnerConnected,
    required double secondsLeft,
    double? rejoinSecondsLeft,
    required double air,
    required List<String> openDoors,
    required double evacueeX,
    required double evacueeZ,
    required double evacueeYaw,
    required int correctionId,
    String? puzzleRoom,
    required int puzzlesSolved,
    required int wrongAnswers,
    required int messageId,
    String? message,
    required bool messageGood,
    _idq4jgwe.GameResult? result,
    _iejjigvo.EvacueePanel? evacuee,
    _is0tvnyu.WardenPanel? warden,
  }) : super._(
         code: code,
         role: role,
         phase: phase,
         partnerJoined: partnerJoined,
         partnerConnected: partnerConnected,
         secondsLeft: secondsLeft,
         rejoinSecondsLeft: rejoinSecondsLeft,
         air: air,
         openDoors: openDoors,
         evacueeX: evacueeX,
         evacueeZ: evacueeZ,
         evacueeYaw: evacueeYaw,
         correctionId: correctionId,
         puzzleRoom: puzzleRoom,
         puzzlesSolved: puzzlesSolved,
         wrongAnswers: wrongAnswers,
         messageId: messageId,
         message: message,
         messageGood: messageGood,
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
    bool? partnerJoined,
    bool? partnerConnected,
    double? secondsLeft,
    Object? rejoinSecondsLeft = _Undefined,
    double? air,
    List<String>? openDoors,
    double? evacueeX,
    double? evacueeZ,
    double? evacueeYaw,
    int? correctionId,
    Object? puzzleRoom = _Undefined,
    int? puzzlesSolved,
    int? wrongAnswers,
    int? messageId,
    Object? message = _Undefined,
    bool? messageGood,
    _idq4jgwe.GameResult? result = const _UndefinedGameView$result(),
    _iejjigvo.EvacueePanel? evacuee = const _UndefinedGameView$evacuee(),
    _is0tvnyu.WardenPanel? warden = const _UndefinedGameView$warden(),
  }) {
    return GameView(
      code: code ?? this.code,
      role: role ?? this.role,
      phase: phase ?? this.phase,
      partnerJoined: partnerJoined ?? this.partnerJoined,
      partnerConnected: partnerConnected ?? this.partnerConnected,
      secondsLeft: secondsLeft ?? this.secondsLeft,
      rejoinSecondsLeft: rejoinSecondsLeft is double?
          ? rejoinSecondsLeft
          : this.rejoinSecondsLeft,
      air: air ?? this.air,
      openDoors: openDoors ?? this.openDoors.map((e0) => e0).toList(),
      evacueeX: evacueeX ?? this.evacueeX,
      evacueeZ: evacueeZ ?? this.evacueeZ,
      evacueeYaw: evacueeYaw ?? this.evacueeYaw,
      correctionId: correctionId ?? this.correctionId,
      puzzleRoom: puzzleRoom is String? ? puzzleRoom : this.puzzleRoom,
      puzzlesSolved: puzzlesSolved ?? this.puzzlesSolved,
      wrongAnswers: wrongAnswers ?? this.wrongAnswers,
      messageId: messageId ?? this.messageId,
      message: message is String? ? message : this.message,
      messageGood: messageGood ?? this.messageGood,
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
