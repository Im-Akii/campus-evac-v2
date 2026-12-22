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
import '../../game/models/input_type.dart' as _igqxirgz;

/// Anything a player does. The server checks all of it.
abstract class PlayerInput
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PlayerInput._({
    required this.type,
    this.x,
    this.z,
    this.yaw,
    this.optionId,
  });

  factory PlayerInput({
    required _igqxirgz.InputType type,
    double? x,
    double? z,
    double? yaw,
    String? optionId,
  }) = _PlayerInputImpl;

  factory PlayerInput.fromJson(Map<String, dynamic> jsonSerialization) {
    return PlayerInput(
      type: _igqxirgz.InputType.fromJson((jsonSerialization['type'] as String)),
      x: (jsonSerialization['x'] as num?)?.toDouble(),
      z: (jsonSerialization['z'] as num?)?.toDouble(),
      yaw: (jsonSerialization['yaw'] as num?)?.toDouble(),
      optionId: jsonSerialization['optionId'] as String?,
    );
  }

  _igqxirgz.InputType type;

  double? x;

  double? z;

  double? yaw;

  String? optionId;

  /// Returns a shallow copy of this [PlayerInput]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PlayerInput copyWith({
    _igqxirgz.InputType? type,
    double? x,
    double? z,
    double? yaw,
    String? optionId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PlayerInput',
      'type': type.toJson(),
      if (x != null) 'x': x,
      if (z != null) 'z': z,
      if (yaw != null) 'yaw': yaw,
      if (optionId != null) 'optionId': optionId,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PlayerInput',
      'type': type.toJson(),
      if (x != null) 'x': x,
      if (z != null) 'z': z,
      if (yaw != null) 'yaw': yaw,
      if (optionId != null) 'optionId': optionId,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _PlayerInputImpl extends PlayerInput {
  _PlayerInputImpl({
    required _igqxirgz.InputType type,
    double? x,
    double? z,
    double? yaw,
    String? optionId,
  }) : super._(
         type: type,
         x: x,
         z: z,
         yaw: yaw,
         optionId: optionId,
       );

  /// Returns a shallow copy of this [PlayerInput]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PlayerInput copyWith({
    _igqxirgz.InputType? type,
    Object? x = _Undefined,
    Object? z = _Undefined,
    Object? yaw = _Undefined,
    Object? optionId = _Undefined,
  }) {
    return PlayerInput(
      type: type ?? this.type,
      x: x is double? ? x : this.x,
      z: z is double? ? z : this.z,
      yaw: yaw is double? ? yaw : this.yaw,
      optionId: optionId is String? ? optionId : this.optionId,
    );
  }
}
