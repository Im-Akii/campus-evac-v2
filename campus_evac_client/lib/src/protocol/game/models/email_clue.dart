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

abstract class EmailClue
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  EmailClue._({
    required this.id,
    required this.senderName,
    required this.senderAddress,
    required this.subject,
    required this.body,
  });

  factory EmailClue({
    required String id,
    required String senderName,
    required String senderAddress,
    required String subject,
    required String body,
  }) = _EmailClueImpl;

  factory EmailClue.fromJson(Map<String, dynamic> jsonSerialization) {
    return EmailClue(
      id: jsonSerialization['id'] as String,
      senderName: jsonSerialization['senderName'] as String,
      senderAddress: jsonSerialization['senderAddress'] as String,
      subject: jsonSerialization['subject'] as String,
      body: jsonSerialization['body'] as String,
    );
  }

  String id;

  String senderName;

  String senderAddress;

  String subject;

  String body;

  /// Returns a shallow copy of this [EmailClue]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  EmailClue copyWith({
    String? id,
    String? senderName,
    String? senderAddress,
    String? subject,
    String? body,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'EmailClue',
      'id': id,
      'senderName': senderName,
      'senderAddress': senderAddress,
      'subject': subject,
      'body': body,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'EmailClue',
      'id': id,
      'senderName': senderName,
      'senderAddress': senderAddress,
      'subject': subject,
      'body': body,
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
    required String senderAddress,
    required String subject,
    required String body,
  }) : super._(
         id: id,
         senderName: senderName,
         senderAddress: senderAddress,
         subject: subject,
         body: body,
       );

  /// Returns a shallow copy of this [EmailClue]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  EmailClue copyWith({
    String? id,
    String? senderName,
    String? senderAddress,
    String? subject,
    String? body,
  }) {
    return EmailClue(
      id: id ?? this.id,
      senderName: senderName ?? this.senderName,
      senderAddress: senderAddress ?? this.senderAddress,
      subject: subject ?? this.subject,
      body: body ?? this.body,
    );
  }
}
