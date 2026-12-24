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

/// A backup drive in the server room, as the evacuee sees it.
abstract class DriveClue
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  DriveClue._({
    required this.id,
    required this.made,
    required this.isComplete,
  });

  factory DriveClue({
    required String id,
    required String made,
    required bool isComplete,
  }) = _DriveClueImpl;

  factory DriveClue.fromJson(Map<String, dynamic> jsonSerialization) {
    return DriveClue(
      id: jsonSerialization['id'] as String,
      made: jsonSerialization['made'] as String,
      isComplete: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['isComplete'],
      ),
    );
  }

  String id;

  /// When the backup was made, such as 14:05.
  String made;

  /// Whether its light says that the backup is complete.
  bool isComplete;

  /// Returns a shallow copy of this [DriveClue]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  DriveClue copyWith({
    String? id,
    String? made,
    bool? isComplete,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DriveClue',
      'id': id,
      'made': made,
      'isComplete': isComplete,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DriveClue',
      'id': id,
      'made': made,
      'isComplete': isComplete,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _DriveClueImpl extends DriveClue {
  _DriveClueImpl({
    required String id,
    required String made,
    required bool isComplete,
  }) : super._(
         id: id,
         made: made,
         isComplete: isComplete,
       );

  /// Returns a shallow copy of this [DriveClue]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  DriveClue copyWith({
    String? id,
    String? made,
    bool? isComplete,
  }) {
    return DriveClue(
      id: id ?? this.id,
      made: made ?? this.made,
      isComplete: isComplete ?? this.isComplete,
    );
  }
}
