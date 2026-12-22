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

/// News for both players. It must never hold a clue or an answer that is still
/// open.
abstract class Notice
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  Notice._({
    required this.id,
    required this.good,
    required this.title,
    required this.text,
  });

  factory Notice({
    required int id,
    required bool good,
    required String title,
    required String text,
  }) = _NoticeImpl;

  factory Notice.fromJson(Map<String, dynamic> jsonSerialization) {
    return Notice(
      id: jsonSerialization['id'] as int,
      good: _isc.BoolJsonExtension.fromJson(jsonSerialization['good']),
      title: jsonSerialization['title'] as String,
      text: jsonSerialization['text'] as String,
    );
  }

  int id;

  bool good;

  String title;

  String text;

  /// Returns a shallow copy of this [Notice]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  Notice copyWith({
    int? id,
    bool? good,
    String? title,
    String? text,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Notice',
      'id': id,
      'good': good,
      'title': title,
      'text': text,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Notice',
      'id': id,
      'good': good,
      'title': title,
      'text': text,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _NoticeImpl extends Notice {
  _NoticeImpl({
    required int id,
    required bool good,
    required String title,
    required String text,
  }) : super._(
         id: id,
         good: good,
         title: title,
         text: text,
       );

  /// Returns a shallow copy of this [Notice]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  Notice copyWith({
    int? id,
    bool? good,
    String? title,
    String? text,
  }) {
    return Notice(
      id: id ?? this.id,
      good: good ?? this.good,
      title: title ?? this.title,
      text: text ?? this.text,
    );
  }
}
