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

abstract class ComputerClue
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ComputerClue._({
    required this.id,
    required this.label,
    required this.address,
    required this.screen,
  });

  factory ComputerClue({
    required String id,
    required String label,
    required String address,
    required String screen,
  }) = _ComputerClueImpl;

  factory ComputerClue.fromJson(Map<String, dynamic> jsonSerialization) {
    return ComputerClue(
      id: jsonSerialization['id'] as String,
      label: jsonSerialization['label'] as String,
      address: jsonSerialization['address'] as String,
      screen: jsonSerialization['screen'] as String,
    );
  }

  String id;

  String label;

  String address;

  String screen;

  /// Returns a shallow copy of this [ComputerClue]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ComputerClue copyWith({
    String? id,
    String? label,
    String? address,
    String? screen,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ComputerClue',
      'id': id,
      'label': label,
      'address': address,
      'screen': screen,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ComputerClue',
      'id': id,
      'label': label,
      'address': address,
      'screen': screen,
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
    required String label,
    required String address,
    required String screen,
  }) : super._(
         id: id,
         label: label,
         address: address,
         screen: screen,
       );

  /// Returns a shallow copy of this [ComputerClue]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ComputerClue copyWith({
    String? id,
    String? label,
    String? address,
    String? screen,
  }) {
    return ComputerClue(
      id: id ?? this.id,
      label: label ?? this.label,
      address: address ?? this.address,
      screen: screen ?? this.screen,
    );
  }
}
