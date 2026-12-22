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

/// A line of the campus directory. Only ever sent to the evacuee.
abstract class RouteTime
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RouteTime._({
    required this.from,
    required this.to,
    required this.seconds,
  });

  factory RouteTime({
    required String from,
    required String to,
    required int seconds,
  }) = _RouteTimeImpl;

  factory RouteTime.fromJson(Map<String, dynamic> jsonSerialization) {
    return RouteTime(
      from: jsonSerialization['from'] as String,
      to: jsonSerialization['to'] as String,
      seconds: jsonSerialization['seconds'] as int,
    );
  }

  String from;

  String to;

  /// The shortest time it takes to get from one to the other.
  int seconds;

  /// Returns a shallow copy of this [RouteTime]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RouteTime copyWith({
    String? from,
    String? to,
    int? seconds,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RouteTime',
      'from': from,
      'to': to,
      'seconds': seconds,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RouteTime',
      'from': from,
      'to': to,
      'seconds': seconds,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _RouteTimeImpl extends RouteTime {
  _RouteTimeImpl({
    required String from,
    required String to,
    required int seconds,
  }) : super._(
         from: from,
         to: to,
         seconds: seconds,
       );

  /// Returns a shallow copy of this [RouteTime]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RouteTime copyWith({
    String? from,
    String? to,
    int? seconds,
  }) {
    return RouteTime(
      from: from ?? this.from,
      to: to ?? this.to,
      seconds: seconds ?? this.seconds,
    );
  }
}
