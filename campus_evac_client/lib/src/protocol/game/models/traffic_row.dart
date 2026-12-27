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

/// Network traffic of one lab computer. Only ever sent to the warden.
abstract class TrafficRow
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  TrafficRow._({
    required this.id,
    required this.megabytes,
    required this.sendsTo,
  });

  factory TrafficRow({
    required String id,
    required int megabytes,
    required String sendsTo,
  }) = _TrafficRowImpl;

  factory TrafficRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return TrafficRow(
      id: jsonSerialization['id'] as String,
      megabytes: jsonSerialization['megabytes'] as int,
      sendsTo: jsonSerialization['sendsTo'] as String,
    );
  }

  String id;

  /// Sent per second.
  int megabytes;

  /// Where it goes: the school's own server, or an address outside.
  String sendsTo;

  /// Returns a shallow copy of this [TrafficRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  TrafficRow copyWith({
    String? id,
    int? megabytes,
    String? sendsTo,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'TrafficRow',
      'id': id,
      'megabytes': megabytes,
      'sendsTo': sendsTo,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'TrafficRow',
      'id': id,
      'megabytes': megabytes,
      'sendsTo': sendsTo,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _TrafficRowImpl extends TrafficRow {
  _TrafficRowImpl({
    required String id,
    required int megabytes,
    required String sendsTo,
  }) : super._(
         id: id,
         megabytes: megabytes,
         sendsTo: sendsTo,
       );

  /// Returns a shallow copy of this [TrafficRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  TrafficRow copyWith({
    String? id,
    int? megabytes,
    String? sendsTo,
  }) {
    return TrafficRow(
      id: id ?? this.id,
      megabytes: megabytes ?? this.megabytes,
      sendsTo: sendsTo ?? this.sendsTo,
    );
  }
}
