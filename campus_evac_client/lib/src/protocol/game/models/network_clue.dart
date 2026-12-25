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

/// A wireless network that the scanner in the gym hears.
abstract class NetworkClue
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  NetworkClue._({
    required this.id,
    required this.name,
    required this.code,
  });

  factory NetworkClue({
    required String id,
    required String name,
    required String code,
  }) = _NetworkClueImpl;

  factory NetworkClue.fromJson(Map<String, dynamic> jsonSerialization) {
    return NetworkClue(
      id: jsonSerialization['id'] as String,
      name: jsonSerialization['name'] as String,
      code: jsonSerialization['code'] as String,
    );
  }

  String id;

  String name;

  /// The code of the access point it comes from.
  String code;

  /// Returns a shallow copy of this [NetworkClue]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  NetworkClue copyWith({
    String? id,
    String? name,
    String? code,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'NetworkClue',
      'id': id,
      'name': name,
      'code': code,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'NetworkClue',
      'id': id,
      'name': name,
      'code': code,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _NetworkClueImpl extends NetworkClue {
  _NetworkClueImpl({
    required String id,
    required String name,
    required String code,
  }) : super._(
         id: id,
         name: name,
         code: code,
       );

  /// Returns a shallow copy of this [NetworkClue]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  NetworkClue copyWith({
    String? id,
    String? name,
    String? code,
  }) {
    return NetworkClue(
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
    );
  }
}
