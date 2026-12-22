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

/// What one lab computer has on its screen. Only ever sent to the evacuee.
abstract class ComputerClue
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ComputerClue._({
    required this.id,
    required this.activity,
  });

  factory ComputerClue({
    required String id,
    required String activity,
  }) = _ComputerClueImpl;

  factory ComputerClue.fromJson(Map<String, dynamic> jsonSerialization) {
    return ComputerClue(
      id: jsonSerialization['id'] as String,
      activity: jsonSerialization['activity'] as String,
    );
  }

  String id;

  String activity;

  /// Returns a shallow copy of this [ComputerClue]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ComputerClue copyWith({
    String? id,
    String? activity,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ComputerClue',
      'id': id,
      'activity': activity,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ComputerClue',
      'id': id,
      'activity': activity,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _ComputerClueImpl extends ComputerClue {
  _ComputerClueImpl({
    required String id,
    required String activity,
  }) : super._(
         id: id,
         activity: activity,
       );

  /// Returns a shallow copy of this [ComputerClue]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ComputerClue copyWith({
    String? id,
    String? activity,
  }) {
    return ComputerClue(
      id: id ?? this.id,
      activity: activity ?? this.activity,
    );
  }
}
