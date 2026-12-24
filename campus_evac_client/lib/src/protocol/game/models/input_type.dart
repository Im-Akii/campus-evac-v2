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

enum InputType implements _isc.SerializableModel {
  move,

  /// The evacuee picks up the access card.
  takeCard,

  /// The evacuee acts on a target: scan, report, isolate, revoke or request.
  choose,

  /// The warden authorizes a target.
  authorize,

  /// The warden marks a device for the evacuee, or takes the mark away.
  mark,
  askHint,

  /// The warden gives another part of the school power.
  power,

  /// The warden says which staircase to take.
  stairs,
  start,
  swapRoles,
  setLevel,
  playAgain,

  /// Writes something to the other player.
  say,

  /// The app is still there. It says so when it has nothing else to say.
  here;

  static InputType fromJson(String name) {
    switch (name) {
      case 'move':
        return InputType.move;
      case 'takeCard':
        return InputType.takeCard;
      case 'choose':
        return InputType.choose;
      case 'authorize':
        return InputType.authorize;
      case 'mark':
        return InputType.mark;
      case 'askHint':
        return InputType.askHint;
      case 'power':
        return InputType.power;
      case 'stairs':
        return InputType.stairs;
      case 'start':
        return InputType.start;
      case 'swapRoles':
        return InputType.swapRoles;
      case 'setLevel':
        return InputType.setLevel;
      case 'playAgain':
        return InputType.playAgain;
      case 'say':
        return InputType.say;
      case 'here':
        return InputType.here;
      default:
        throw ArgumentError('Value "$name" cannot be converted to "InputType"');
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
