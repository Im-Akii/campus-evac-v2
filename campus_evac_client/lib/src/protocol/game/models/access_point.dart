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

/// Where an access point of the school belongs, as the warden sees it.
abstract class AccessPoint
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AccessPoint._({
    required this.code,
    required this.place,
  });

  factory AccessPoint({
    required String code,
    required String place,
  }) = _AccessPointImpl;

  factory AccessPoint.fromJson(Map<String, dynamic> jsonSerialization) {
    return AccessPoint(
      code: jsonSerialization['code'] as String,
      place: jsonSerialization['place'] as String,
    );
  }

  String code;

  String place;

  /// Returns a shallow copy of this [AccessPoint]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AccessPoint copyWith({
    String? code,
    String? place,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AccessPoint',
      'code': code,
      'place': place,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AccessPoint',
      'code': code,
      'place': place,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _AccessPointImpl extends AccessPoint {
  _AccessPointImpl({
    required String code,
    required String place,
  }) : super._(
         code: code,
         place: place,
       );

  /// Returns a shallow copy of this [AccessPoint]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AccessPoint copyWith({
    String? code,
    String? place,
  }) {
    return AccessPoint(
      code: code ?? this.code,
      place: place ?? this.place,
    );
  }
}
