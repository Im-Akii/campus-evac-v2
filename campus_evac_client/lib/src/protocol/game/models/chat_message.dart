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

/// Something a player said to the other one in the game, for teams that are not
/// on a call. The server passes it on as it was typed and adds nothing.
abstract class ChatMessage
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ChatMessage._({
    required this.id,
    required this.mine,
    required this.text,
  });

  factory ChatMessage({
    required int id,
    required bool mine,
    required String text,
  }) = _ChatMessageImpl;

  factory ChatMessage.fromJson(Map<String, dynamic> jsonSerialization) {
    return ChatMessage(
      id: jsonSerialization['id'] as int,
      mine: _isc.BoolJsonExtension.fromJson(jsonSerialization['mine']),
      text: jsonSerialization['text'] as String,
    );
  }

  int id;

  /// Whether the player who gets this view wrote it.
  bool mine;

  String text;

  /// Returns a shallow copy of this [ChatMessage]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ChatMessage copyWith({
    int? id,
    bool? mine,
    String? text,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ChatMessage',
      'id': id,
      'mine': mine,
      'text': text,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ChatMessage',
      'id': id,
      'mine': mine,
      'text': text,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _ChatMessageImpl extends ChatMessage {
  _ChatMessageImpl({
    required int id,
    required bool mine,
    required String text,
  }) : super._(
         id: id,
         mine: mine,
         text: text,
       );

  /// Returns a shallow copy of this [ChatMessage]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ChatMessage copyWith({
    int? id,
    bool? mine,
    String? text,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      mine: mine ?? this.mine,
      text: text ?? this.text,
    );
  }
}
