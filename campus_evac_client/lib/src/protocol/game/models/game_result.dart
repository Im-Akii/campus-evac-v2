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
import '../../game/models/incident_result.dart' as _i3qglwpd;
import '../../game/models/score_part.dart' as _iwrsr6on;

abstract class GameResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  GameResult._({
    required this.escaped,
    required this.headline,
    required this.detail,
    required this.secondsUsed,
    required this.roomsSecured,
    required this.wrongChoices,
    required this.air,
    required this.score,
    required this.grade,
    required this.scoreParts,
    required this.incidents,
  });

  factory GameResult({
    required bool escaped,
    required String headline,
    required String detail,
    required int secondsUsed,
    required int roomsSecured,
    required int wrongChoices,
    required int air,
    required int score,
    required String grade,
    required List<_iwrsr6on.ScorePart> scoreParts,
    required List<_i3qglwpd.IncidentResult> incidents,
  }) = _GameResultImpl;

  factory GameResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return GameResult(
      escaped: _isc.BoolJsonExtension.fromJson(jsonSerialization['escaped']),
      headline: jsonSerialization['headline'] as String,
      detail: jsonSerialization['detail'] as String,
      secondsUsed: jsonSerialization['secondsUsed'] as int,
      roomsSecured: jsonSerialization['roomsSecured'] as int,
      wrongChoices: jsonSerialization['wrongChoices'] as int,
      air: jsonSerialization['air'] as int,
      score: jsonSerialization['score'] as int,
      grade: jsonSerialization['grade'] as String,
      scoreParts: _iec0wnde.Protocol().deserialize<List<_iwrsr6on.ScorePart>>(
        jsonSerialization['scoreParts'],
      ),
      incidents: _iec0wnde.Protocol()
          .deserialize<List<_i3qglwpd.IncidentResult>>(
            jsonSerialization['incidents'],
          ),
    );
  }

  bool escaped;

  String headline;

  String detail;

  int secondsUsed;

  int roomsSecured;

  int wrongChoices;

  int air;

  int score;

  String grade;

  List<_iwrsr6on.ScorePart> scoreParts;

  List<_i3qglwpd.IncidentResult> incidents;

  /// Returns a shallow copy of this [GameResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  GameResult copyWith({
    bool? escaped,
    String? headline,
    String? detail,
    int? secondsUsed,
    int? roomsSecured,
    int? wrongChoices,
    int? air,
    int? score,
    String? grade,
    List<_iwrsr6on.ScorePart>? scoreParts,
    List<_i3qglwpd.IncidentResult>? incidents,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'GameResult',
      'escaped': escaped,
      'headline': headline,
      'detail': detail,
      'secondsUsed': secondsUsed,
      'roomsSecured': roomsSecured,
      'wrongChoices': wrongChoices,
      'air': air,
      'score': score,
      'grade': grade,
      'scoreParts': scoreParts.toJson(valueToJson: (v) => v.toJson()),
      'incidents': incidents.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'GameResult',
      'escaped': escaped,
      'headline': headline,
      'detail': detail,
      'secondsUsed': secondsUsed,
      'roomsSecured': roomsSecured,
      'wrongChoices': wrongChoices,
      'air': air,
      'score': score,
      'grade': grade,
      'scoreParts': scoreParts.toJson(
        valueToJson: (v) => v.toJsonForProtocol(),
      ),
      'incidents': incidents.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _GameResultImpl extends GameResult {
  _GameResultImpl({
    required bool escaped,
    required String headline,
    required String detail,
    required int secondsUsed,
    required int roomsSecured,
    required int wrongChoices,
    required int air,
    required int score,
    required String grade,
    required List<_iwrsr6on.ScorePart> scoreParts,
    required List<_i3qglwpd.IncidentResult> incidents,
  }) : super._(
         escaped: escaped,
         headline: headline,
         detail: detail,
         secondsUsed: secondsUsed,
         roomsSecured: roomsSecured,
         wrongChoices: wrongChoices,
         air: air,
         score: score,
         grade: grade,
         scoreParts: scoreParts,
         incidents: incidents,
       );

  /// Returns a shallow copy of this [GameResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  GameResult copyWith({
    bool? escaped,
    String? headline,
    String? detail,
    int? secondsUsed,
    int? roomsSecured,
    int? wrongChoices,
    int? air,
    int? score,
    String? grade,
    List<_iwrsr6on.ScorePart>? scoreParts,
    List<_i3qglwpd.IncidentResult>? incidents,
  }) {
    return GameResult(
      escaped: escaped ?? this.escaped,
      headline: headline ?? this.headline,
      detail: detail ?? this.detail,
      secondsUsed: secondsUsed ?? this.secondsUsed,
      roomsSecured: roomsSecured ?? this.roomsSecured,
      wrongChoices: wrongChoices ?? this.wrongChoices,
      air: air ?? this.air,
      score: score ?? this.score,
      grade: grade ?? this.grade,
      scoreParts:
          scoreParts ?? this.scoreParts.map((e0) => e0.copyWith()).toList(),
      incidents:
          incidents ?? this.incidents.map((e0) => e0.copyWith()).toList(),
    );
  }
}
