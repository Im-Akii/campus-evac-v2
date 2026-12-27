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

/// An account that is signed in right now. Only ever sent to the warden.
abstract class SignIn
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  SignIn._({
    required this.person,
    required this.place,
  });

  factory SignIn({
    required String person,
    required String place,
  }) = _SignInImpl;

  factory SignIn.fromJson(Map<String, dynamic> jsonSerialization) {
    return SignIn(
      person: jsonSerialization['person'] as String,
      place: jsonSerialization['place'] as String,
    );
  }

  String person;

  /// The room of the computer.
  String place;

  /// Returns a shallow copy of this [SignIn]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SignIn copyWith({
    String? person,
    String? place,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'SignIn',
      'person': person,
      'place': place,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'SignIn',
      'person': person,
      'place': place,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _SignInImpl extends SignIn {
  _SignInImpl({
    required String person,
    required String place,
  }) : super._(
         person: person,
         place: place,
       );

  /// Returns a shallow copy of this [SignIn]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SignIn copyWith({
    String? person,
    String? place,
  }) {
    return SignIn(
      person: person ?? this.person,
      place: place ?? this.place,
    );
  }
}
