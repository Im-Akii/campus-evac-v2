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

/// Proof that a player holds a seat. The token is secret to that player.
abstract class SeatTicket
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  SeatTicket._({
    required this.code,
    required this.token,
  });

  factory SeatTicket({
    required String code,
    required String token,
  }) = _SeatTicketImpl;

  factory SeatTicket.fromJson(Map<String, dynamic> jsonSerialization) {
    return SeatTicket(
      code: jsonSerialization['code'] as String,
      token: jsonSerialization['token'] as String,
    );
  }

  String code;

  String token;

  /// Returns a shallow copy of this [SeatTicket]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SeatTicket copyWith({
    String? code,
    String? token,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'SeatTicket',
      'code': code,
      'token': token,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'SeatTicket',
      'code': code,
      'token': token,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _SeatTicketImpl extends SeatTicket {
  _SeatTicketImpl({
    required String code,
    required String token,
  }) : super._(
         code: code,
         token: token,
       );

  /// Returns a shallow copy of this [SeatTicket]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SeatTicket copyWith({
    String? code,
    String? token,
  }) {
    return SeatTicket(
      code: code ?? this.code,
      token: token ?? this.token,
    );
  }
}
