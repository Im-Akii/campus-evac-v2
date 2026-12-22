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
import 'package:serverpod_client/serverpod_client.dart' as _isc;

abstract class ScorePart
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ScorePart._({
    required this.label,
    required this.points,
    required this.outOf,
  });

  factory ScorePart({
    required String label,
    required int points,
    required int outOf,
  }) = _ScorePartImpl;

  factory ScorePart.fromJson(Map<String, dynamic> jsonSerialization) {
    return ScorePart(
      label: jsonSerialization['label'] as String,
      points: jsonSerialization['points'] as int,
      outOf: jsonSerialization['outOf'] as int,
    );
  }

  String label;

  int points;

  int outOf;

  /// Returns a shallow copy of this [ScorePart]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ScorePart copyWith({
    String? label,
    int? points,
    int? outOf,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ScorePart',
      'label': label,
      'points': points,
      'outOf': outOf,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ScorePart',
      'label': label,
      'points': points,
      'outOf': outOf,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _ScorePartImpl extends ScorePart {
  _ScorePartImpl({
    required String label,
    required int points,
    required int outOf,
  }) : super._(
         label: label,
         points: points,
         outOf: outOf,
       );

  /// Returns a shallow copy of this [ScorePart]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ScorePart copyWith({
    String? label,
    int? points,
    int? outOf,
  }) {
    return ScorePart(
      label: label ?? this.label,
      points: points ?? this.points,
      outOf: outOf ?? this.outOf,
    );
  }
}
