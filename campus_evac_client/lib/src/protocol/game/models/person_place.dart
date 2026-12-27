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

/// A line of the people board. Only ever sent to the evacuee.
abstract class PersonPlace
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PersonPlace._({
    required this.person,
    required this.job,
    required this.place,
  });

  factory PersonPlace({
    required String person,
    required String job,
    required String place,
  }) = _PersonPlaceImpl;

  factory PersonPlace.fromJson(Map<String, dynamic> jsonSerialization) {
    return PersonPlace(
      person: jsonSerialization['person'] as String,
      job: jsonSerialization['job'] as String,
      place: jsonSerialization['place'] as String,
    );
  }

  String person;

  String job;

  /// Where they are right now.
  String place;

  /// Returns a shallow copy of this [PersonPlace]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PersonPlace copyWith({
    String? person,
    String? job,
    String? place,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PersonPlace',
      'person': person,
      'job': job,
      'place': place,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PersonPlace',
      'person': person,
      'job': job,
      'place': place,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _PersonPlaceImpl extends PersonPlace {
  _PersonPlaceImpl({
    required String person,
    required String job,
    required String place,
  }) : super._(
         person: person,
         job: job,
         place: place,
       );

  /// Returns a shallow copy of this [PersonPlace]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PersonPlace copyWith({
    String? person,
    String? job,
    String? place,
  }) {
    return PersonPlace(
      person: person ?? this.person,
      job: job ?? this.job,
      place: place ?? this.place,
    );
  }
}
