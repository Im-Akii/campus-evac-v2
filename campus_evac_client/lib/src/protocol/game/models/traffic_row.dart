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

abstract class TrafficRow
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  TrafficRow._({
    required this.address,
    required this.destination,
    required this.sentKbps,
    required this.receivedKbps,
  });

  factory TrafficRow({
    required String address,
    required String destination,
    required int sentKbps,
    required int receivedKbps,
  }) = _TrafficRowImpl;

  factory TrafficRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return TrafficRow(
      address: jsonSerialization['address'] as String,
      destination: jsonSerialization['destination'] as String,
      sentKbps: jsonSerialization['sentKbps'] as int,
      receivedKbps: jsonSerialization['receivedKbps'] as int,
    );
  }

  String address;

  String destination;

  int sentKbps;

  int receivedKbps;

  /// Returns a shallow copy of this [TrafficRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  TrafficRow copyWith({
    String? address,
    String? destination,
    int? sentKbps,
    int? receivedKbps,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'TrafficRow',
      'address': address,
      'destination': destination,
      'sentKbps': sentKbps,
      'receivedKbps': receivedKbps,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'TrafficRow',
      'address': address,
      'destination': destination,
      'sentKbps': sentKbps,
      'receivedKbps': receivedKbps,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _TrafficRowImpl extends TrafficRow {
  _TrafficRowImpl({
    required String address,
    required String destination,
    required int sentKbps,
    required int receivedKbps,
  }) : super._(
         address: address,
         destination: destination,
         sentKbps: sentKbps,
         receivedKbps: receivedKbps,
       );

  /// Returns a shallow copy of this [TrafficRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  TrafficRow copyWith({
    String? address,
    String? destination,
    int? sentKbps,
    int? receivedKbps,
  }) {
    return TrafficRow(
      address: address ?? this.address,
      destination: destination ?? this.destination,
      sentKbps: sentKbps ?? this.sentKbps,
      receivedKbps: receivedKbps ?? this.receivedKbps,
    );
  }
}
