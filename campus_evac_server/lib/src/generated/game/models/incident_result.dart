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
import 'package:serverpod/serverpod.dart' as _is;

/// How the team did with one of the three incidents.
abstract class IncidentResult
    implements _is.SerializableModel, _is.ProtocolSerialization {
  IncidentResult._({
    required this.room,
    required this.threat,
    required this.skill,
    required this.contained,
    required this.wrongChoices,
  });

  factory IncidentResult({
    required String room,
    required String threat,
    required String skill,
    required bool contained,
    required int wrongChoices,
  }) = _IncidentResultImpl;

  factory IncidentResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return IncidentResult(
      room: jsonSerialization['room'] as String,
      threat: jsonSerialization['threat'] as String,
      skill: jsonSerialization['skill'] as String,
      contained: _is.BoolJsonExtension.fromJson(jsonSerialization['contained']),
      wrongChoices: jsonSerialization['wrongChoices'] as int,
    );
  }

  String room;

  String threat;

  String skill;

  bool contained;

  int wrongChoices;

  /// Returns a shallow copy of this [IncidentResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  IncidentResult copyWith({
    String? room,
    String? threat,
    String? skill,
    bool? contained,
    int? wrongChoices,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'IncidentResult',
      'room': room,
      'threat': threat,
      'skill': skill,
      'contained': contained,
      'wrongChoices': wrongChoices,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'IncidentResult',
      'room': room,
      'threat': threat,
      'skill': skill,
      'contained': contained,
      'wrongChoices': wrongChoices,
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _IncidentResultImpl extends IncidentResult {
  _IncidentResultImpl({
    required String room,
    required String threat,
    required String skill,
    required bool contained,
    required int wrongChoices,
  }) : super._(
         room: room,
         threat: threat,
         skill: skill,
         contained: contained,
         wrongChoices: wrongChoices,
       );

  /// Returns a shallow copy of this [IncidentResult]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  IncidentResult copyWith({
    String? room,
    String? threat,
    String? skill,
    bool? contained,
    int? wrongChoices,
  }) {
    return IncidentResult(
      room: room ?? this.room,
      threat: threat ?? this.threat,
      skill: skill ?? this.skill,
      contained: contained ?? this.contained,
      wrongChoices: wrongChoices ?? this.wrongChoices,
    );
  }
}
