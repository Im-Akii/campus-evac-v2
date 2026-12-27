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

/// An email at the mail terminal. Only ever sent to the evacuee.
abstract class EmailClue
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  EmailClue._({
    required this.id,
    required this.senderName,
    required this.subject,
    required this.button,
    required this.link,
  });

  factory EmailClue({
    required String id,
    required String senderName,
    required String subject,
    required String button,
    required String link,
  }) = _EmailClueImpl;

  factory EmailClue.fromJson(Map<String, dynamic> jsonSerialization) {
    return EmailClue(
      id: jsonSerialization['id'] as String,
      senderName: jsonSerialization['senderName'] as String,
      subject: jsonSerialization['subject'] as String,
      button: jsonSerialization['button'] as String,
      link: jsonSerialization['link'] as String,
    );
  }

  String id;

  String senderName;

  String subject;

  /// What the button in the email says.
  String button;

  /// The website that the button really leads to.
  String link;

  /// Returns a shallow copy of this [EmailClue]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  EmailClue copyWith({
    String? id,
    String? senderName,
    String? subject,
    String? button,
    String? link,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'EmailClue',
      'id': id,
      'senderName': senderName,
      'subject': subject,
      'button': button,
      'link': link,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'EmailClue',
      'id': id,
      'senderName': senderName,
      'subject': subject,
      'button': button,
      'link': link,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _EmailClueImpl extends EmailClue {
  _EmailClueImpl({
    required String id,
    required String senderName,
    required String subject,
    required String button,
    required String link,
  }) : super._(
         id: id,
         senderName: senderName,
         subject: subject,
         button: button,
         link: link,
       );

  /// Returns a shallow copy of this [EmailClue]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  EmailClue copyWith({
    String? id,
    String? senderName,
    String? subject,
    String? button,
    String? link,
  }) {
    return EmailClue(
      id: id ?? this.id,
      senderName: senderName ?? this.senderName,
      subject: subject ?? this.subject,
      button: button ?? this.button,
      link: link ?? this.link,
    );
  }
}
