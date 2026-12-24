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

/// A line of the staff list, as the warden sees it.
abstract class StaffContact
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  StaffContact._({
    required this.person,
    required this.phone,
    required this.isOnDuty,
  });

  factory StaffContact({
    required String person,
    required String phone,
    required bool isOnDuty,
  }) = _StaffContactImpl;

  factory StaffContact.fromJson(Map<String, dynamic> jsonSerialization) {
    return StaffContact(
      person: jsonSerialization['person'] as String,
      phone: jsonSerialization['phone'] as String,
      isOnDuty: _isc.BoolJsonExtension.fromJson(jsonSerialization['isOnDuty']),
    );
  }

  String person;

  String phone;

  bool isOnDuty;

  /// Returns a shallow copy of this [StaffContact]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  StaffContact copyWith({
    String? person,
    String? phone,
    bool? isOnDuty,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'StaffContact',
      'person': person,
      'phone': phone,
      'isOnDuty': isOnDuty,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'StaffContact',
      'person': person,
      'phone': phone,
      'isOnDuty': isOnDuty,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _StaffContactImpl extends StaffContact {
  _StaffContactImpl({
    required String person,
    required String phone,
    required bool isOnDuty,
  }) : super._(
         person: person,
         phone: phone,
         isOnDuty: isOnDuty,
       );

  /// Returns a shallow copy of this [StaffContact]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  StaffContact copyWith({
    String? person,
    String? phone,
    bool? isOnDuty,
  }) {
    return StaffContact(
      person: person ?? this.person,
      phone: phone ?? this.phone,
      isOnDuty: isOnDuty ?? this.isOnDuty,
    );
  }
}
