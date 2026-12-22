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

/// One line of the trusted access record. Only ever sent to the warden.
abstract class AccessCard
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AccessCard._({
    required this.id,
    required this.issuedTo,
  });

  factory AccessCard({
    required String id,
    required String issuedTo,
  }) = _AccessCardImpl;

  factory AccessCard.fromJson(Map<String, dynamic> jsonSerialization) {
    return AccessCard(
      id: jsonSerialization['id'] as String,
      issuedTo: jsonSerialization['issuedTo'] as String,
    );
  }

  String id;

  String issuedTo;

  /// Returns a shallow copy of this [AccessCard]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AccessCard copyWith({
    String? id,
    String? issuedTo,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AccessCard',
      'id': id,
      'issuedTo': issuedTo,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AccessCard',
      'id': id,
      'issuedTo': issuedTo,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _AccessCardImpl extends AccessCard {
  _AccessCardImpl({
    required String id,
    required String issuedTo,
  }) : super._(
         id: id,
         issuedTo: issuedTo,
       );

  /// Returns a shallow copy of this [AccessCard]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AccessCard copyWith({
    String? id,
    String? issuedTo,
  }) {
    return AccessCard(
      id: id ?? this.id,
      issuedTo: issuedTo ?? this.issuedTo,
    );
  }
}
