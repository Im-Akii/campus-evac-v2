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

/// Where the team is within a room.
enum MissionStep implements _isc.SerializableModel {
  /// Only in the foyer: the access card is still on the desk.
  takeCard,

  /// The players compare evidence. The evacuee acts next.
  investigate,

  /// The evacuee has acted. The warden must authorize the same target.
  authorize,

  /// The door is open. A short pause before the next incident.
  secured,

  /// The gate is open and only the walk to the assembly point is left.
  evacuate;

  static MissionStep fromJson(String name) {
    switch (name) {
      case 'takeCard':
        return MissionStep.takeCard;
      case 'investigate':
        return MissionStep.investigate;
      case 'authorize':
        return MissionStep.authorize;
      case 'secured':
        return MissionStep.secured;
      case 'evacuate':
        return MissionStep.evacuate;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "MissionStep"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
