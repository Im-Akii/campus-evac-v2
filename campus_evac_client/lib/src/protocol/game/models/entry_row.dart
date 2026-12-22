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

abstract class EntryRow
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  EntryRow._({
    required this.time,
    required this.badge,
    required this.place,
  });

  factory EntryRow({
    required String time,
    required String badge,
    required String place,
  }) = _EntryRowImpl;

  factory EntryRow.fromJson(Map<String, dynamic> jsonSerialization) {
    return EntryRow(
      time: jsonSerialization['time'] as String,
      badge: jsonSerialization['badge'] as String,
      place: jsonSerialization['place'] as String,
    );
  }

  String time;

  String badge;

  String place;

  /// Returns a shallow copy of this [EntryRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  EntryRow copyWith({
    String? time,
    String? badge,
    String? place,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'EntryRow',
      'time': time,
      'badge': badge,
      'place': place,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'EntryRow',
      'time': time,
      'badge': badge,
      'place': place,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _EntryRowImpl extends EntryRow {
  _EntryRowImpl({
    required String time,
    required String badge,
    required String place,
  }) : super._(
         time: time,
         badge: badge,
         place: place,
       );

  /// Returns a shallow copy of this [EntryRow]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  EntryRow copyWith({
    String? time,
    String? badge,
    String? place,
  }) {
    return EntryRow(
      time: time ?? this.time,
      badge: badge ?? this.badge,
      place: place ?? this.place,
    );
  }
}
