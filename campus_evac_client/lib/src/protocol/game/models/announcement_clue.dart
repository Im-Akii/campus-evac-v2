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

/// An announcement that waits to go out, as the evacuee sees it.
abstract class AnnouncementClue
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AnnouncementClue._({
    required this.id,
    required this.person,
    required this.phone,
    required this.text,
  });

  factory AnnouncementClue({
    required String id,
    required String person,
    required String phone,
    required String text,
  }) = _AnnouncementClueImpl;

  factory AnnouncementClue.fromJson(Map<String, dynamic> jsonSerialization) {
    return AnnouncementClue(
      id: jsonSerialization['id'] as String,
      person: jsonSerialization['person'] as String,
      phone: jsonSerialization['phone'] as String,
      text: jsonSerialization['text'] as String,
    );
  }

  String id;

  /// Who is said to have sent it.
  String person;

  /// The number it gives for calling back.
  String phone;

  String text;

  /// Returns a shallow copy of this [AnnouncementClue]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AnnouncementClue copyWith({
    String? id,
    String? person,
    String? phone,
    String? text,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AnnouncementClue',
      'id': id,
      'person': person,
      'phone': phone,
      'text': text,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AnnouncementClue',
      'id': id,
      'person': person,
      'phone': phone,
      'text': text,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _AnnouncementClueImpl extends AnnouncementClue {
  _AnnouncementClueImpl({
    required String id,
    required String person,
    required String phone,
    required String text,
  }) : super._(
         id: id,
         person: person,
         phone: phone,
         text: text,
       );

  /// Returns a shallow copy of this [AnnouncementClue]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AnnouncementClue copyWith({
    String? id,
    String? person,
    String? phone,
    String? text,
  }) {
    return AnnouncementClue(
      id: id ?? this.id,
      person: person ?? this.person,
      phone: phone ?? this.phone,
      text: text ?? this.text,
    );
  }
}
