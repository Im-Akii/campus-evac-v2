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

/// A badge on record at the badge terminal. Only ever sent to the evacuee.
abstract class BadgeClue
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  BadgeClue._({
    required this.id,
    required this.holder,
    required this.job,
  });

  factory BadgeClue({
    required String id,
    required String holder,
    required String job,
  }) = _BadgeClueImpl;

  factory BadgeClue.fromJson(Map<String, dynamic> jsonSerialization) {
    return BadgeClue(
      id: jsonSerialization['id'] as String,
      holder: jsonSerialization['holder'] as String,
      job: jsonSerialization['job'] as String,
    );
  }

  String id;

  String holder;

  String job;

  /// Returns a shallow copy of this [BadgeClue]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  BadgeClue copyWith({
    String? id,
    String? holder,
    String? job,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'BadgeClue',
      'id': id,
      'holder': holder,
      'job': job,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'BadgeClue',
      'id': id,
      'holder': holder,
      'job': job,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _BadgeClueImpl extends BadgeClue {
  _BadgeClueImpl({
    required String id,
    required String holder,
    required String job,
  }) : super._(
         id: id,
         holder: holder,
         job: job,
       );

  /// Returns a shallow copy of this [BadgeClue]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  BadgeClue copyWith({
    String? id,
    String? holder,
    String? job,
  }) {
    return BadgeClue(
      id: id ?? this.id,
      holder: holder ?? this.holder,
      job: job ?? this.job,
    );
  }
}
