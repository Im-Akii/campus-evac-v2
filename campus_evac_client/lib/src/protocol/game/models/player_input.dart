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
    this.action,
    this.target,
    this.x,
    this.z,
    this.floor,
    this.yaw,
  });

  factory PlayerInput({
    required _igqxirgz.InputType type,
    int? action,
    String? target,
    double? x,
    double? z,
    int? floor,
    double? yaw,
  }) = _PlayerInputImpl;

  factory PlayerInput.fromJson(Map<String, dynamic> jsonSerialization) {
    return PlayerInput(
      type: _igqxirgz.InputType.fromJson((jsonSerialization['type'] as String)),
      action: jsonSerialization['action'] as int?,
      target: jsonSerialization['target'] as String?,
      x: (jsonSerialization['x'] as num?)?.toDouble(),
      z: (jsonSerialization['z'] as num?)?.toDouble(),
      floor: jsonSerialization['floor'] as int?,
      yaw: (jsonSerialization['yaw'] as num?)?.toDouble(),
    );
  }

  _igqxirgz.InputType type;

  /// Goes up with every action a player takes, so that a repeated or replayed
  /// one is ignored. Not used for movement.
  int? action;

  /// What the action is about: a target, a device, a level or
  /// the words of a message.
  String? target;

  double? x;

  double? z;

  /// 0 on the ground, 1 upstairs.
  int? floor;

  double? yaw;

  /// Returns a shallow copy of this [PlayerInput]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PlayerInput copyWith({
    _igqxirgz.InputType? type,
    int? action,
    String? target,
    double? x,
    double? z,
    int? floor,
    double? yaw,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PlayerInput',
      'type': type.toJson(),
      if (action != null) 'action': action,
      if (target != null) 'target': target,
      if (x != null) 'x': x,
      if (z != null) 'z': z,
      if (floor != null) 'floor': floor,
      if (yaw != null) 'yaw': yaw,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PlayerInput',
      'type': type.toJson(),
      if (action != null) 'action': action,
      if (target != null) 'target': target,
      if (x != null) 'x': x,
      if (z != null) 'z': z,
      if (floor != null) 'floor': floor,
      if (yaw != null) 'yaw': yaw,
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
    int? action,
    String? target,
    double? x,
    double? z,
    int? floor,
    double? yaw,
  }) : super._(
         type: type,
         action: action,
         target: target,
         x: x,
         z: z,
         floor: floor,
         yaw: yaw,
       );

  /// Returns a shallow copy of this [PlayerInput]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PlayerInput copyWith({
    _igqxirgz.InputType? type,
    Object? action = _Undefined,
    Object? target = _Undefined,
    Object? x = _Undefined,
    Object? z = _Undefined,
    Object? floor = _Undefined,
    Object? yaw = _Undefined,
  }) {
    return PlayerInput(
      type: type ?? this.type,
      action: action is int? ? action : this.action,
      target: target is String? ? target : this.target,
      x: x is double? ? x : this.x,
      z: z is double? ? z : this.z,
      floor: floor is int? ? floor : this.floor,
      yaw: yaw is double? ? yaw : this.yaw,
    );
  }
}
