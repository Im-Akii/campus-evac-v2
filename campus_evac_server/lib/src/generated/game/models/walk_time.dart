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
import 'package:serverpod/serverpod.dart' as _is;

abstract class WalkTime
    implements _is.SerializableModel, _is.ProtocolSerialization {
  WalkTime._({
    required this.from,
    required this.to,
    required this.minutes,
  });

  factory WalkTime({
    required String from,
    required String to,
    required int minutes,
  }) = _WalkTimeImpl;

  factory WalkTime.fromJson(Map<String, dynamic> jsonSerialization) {
    return WalkTime(
      from: jsonSerialization['from'] as String,
      to: jsonSerialization['to'] as String,
      minutes: jsonSerialization['minutes'] as int,
    );
  }

  String from;

  String to;

  int minutes;

  /// Returns a shallow copy of this [WalkTime]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  WalkTime copyWith({
    String? from,
    String? to,
    int? minutes,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'WalkTime',
      'from': from,
      'to': to,
      'minutes': minutes,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'WalkTime',
      'from': from,
      'to': to,
      'minutes': minutes,
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _WalkTimeImpl extends WalkTime {
  _WalkTimeImpl({
    required String from,
    required String to,
    required int minutes,
  }) : super._(
         from: from,
         to: to,
         minutes: minutes,
       );

  /// Returns a shallow copy of this [WalkTime]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  WalkTime copyWith({
    String? from,
    String? to,
    int? minutes,
  }) {
    return WalkTime(
      from: from ?? this.from,
      to: to ?? this.to,
      minutes: minutes ?? this.minutes,
    );
  }
}
