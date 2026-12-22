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

/// A camera event: a badge seen at a door. Only ever sent to the warden.
abstract class BadgeSighting
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  BadgeSighting._({
    required this.badge,
    required this.place,
    required this.time,
    required this.second,
  });

  factory BadgeSighting({
    required String badge,
    required String place,
    required String time,
    required int second,
  }) = _BadgeSightingImpl;

  factory BadgeSighting.fromJson(Map<String, dynamic> jsonSerialization) {
    return BadgeSighting(
      badge: jsonSerialization['badge'] as String,
      place: jsonSerialization['place'] as String,
      time: jsonSerialization['time'] as String,
      second: jsonSerialization['second'] as int,
    );
  }

  String badge;

  String place;

  /// Time of day, as hours, minutes and seconds.
  String time;

  /// The same time in seconds, so the app can show how far apart two are.
  int second;

  /// Returns a shallow copy of this [BadgeSighting]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  BadgeSighting copyWith({
    String? badge,
    String? place,
    String? time,
    int? second,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'BadgeSighting',
      'badge': badge,
      'place': place,
      'time': time,
      'second': second,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'BadgeSighting',
      'badge': badge,
      'place': place,
      'time': time,
      'second': second,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _BadgeSightingImpl extends BadgeSighting {
  _BadgeSightingImpl({
    required String badge,
    required String place,
    required String time,
    required int second,
  }) : super._(
         badge: badge,
         place: place,
         time: time,
         second: second,
       );

  /// Returns a shallow copy of this [BadgeSighting]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  BadgeSighting copyWith({
    String? badge,
    String? place,
    String? time,
    int? second,
  }) {
    return BadgeSighting(
      badge: badge ?? this.badge,
      place: place ?? this.place,
      time: time ?? this.time,
      second: second ?? this.second,
    );
  }
}
