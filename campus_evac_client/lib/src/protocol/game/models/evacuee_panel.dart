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
import 'package:campus_evac_client/src/protocol/protocol.dart' as _iec0wnde;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import '../../game/models/badge_clue.dart' as _ibvceds4;
import '../../game/models/computer_clue.dart' as _ihdaye47;
import '../../game/models/email_clue.dart' as _ivrqznpt;
import '../../game/models/walk_time.dart' as _i711mto9;

/// Only ever sent to the evacuee.
abstract class EvacueePanel
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  EvacueePanel._({
    required this.smokeHere,
    required this.atTerminal,
    this.emails,
    this.computers,
    this.badges,
    this.walkTimes,
  });

  factory EvacueePanel({
    required double smokeHere,
    required bool atTerminal,
    List<_ivrqznpt.EmailClue>? emails,
    List<_ihdaye47.ComputerClue>? computers,
    List<_ibvceds4.BadgeClue>? badges,
    List<_i711mto9.WalkTime>? walkTimes,
  }) = _EvacueePanelImpl;

  factory EvacueePanel.fromJson(Map<String, dynamic> jsonSerialization) {
    return EvacueePanel(
      smokeHere: (jsonSerialization['smokeHere'] as num).toDouble(),
      atTerminal: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['atTerminal'],
      ),
      emails: jsonSerialization['emails'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<_ivrqznpt.EmailClue>>(
              jsonSerialization['emails'],
            ),
      computers: jsonSerialization['computers'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<_ihdaye47.ComputerClue>>(
              jsonSerialization['computers'],
            ),
      badges: jsonSerialization['badges'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<_ibvceds4.BadgeClue>>(
              jsonSerialization['badges'],
            ),
      walkTimes: jsonSerialization['walkTimes'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<_i711mto9.WalkTime>>(
              jsonSerialization['walkTimes'],
            ),
    );
  }

  double smokeHere;

  bool atTerminal;

  List<_ivrqznpt.EmailClue>? emails;

  List<_ihdaye47.ComputerClue>? computers;

  List<_ibvceds4.BadgeClue>? badges;

  List<_i711mto9.WalkTime>? walkTimes;

  /// Returns a shallow copy of this [EvacueePanel]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  EvacueePanel copyWith({
    double? smokeHere,
    bool? atTerminal,
    List<_ivrqznpt.EmailClue>? emails =
        const _isc.$UndefinedList<_ivrqznpt.EmailClue>(),
    List<_ihdaye47.ComputerClue>? computers =
        const _isc.$UndefinedList<_ihdaye47.ComputerClue>(),
    List<_ibvceds4.BadgeClue>? badges =
        const _isc.$UndefinedList<_ibvceds4.BadgeClue>(),
    List<_i711mto9.WalkTime>? walkTimes =
        const _isc.$UndefinedList<_i711mto9.WalkTime>(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'EvacueePanel',
      'smokeHere': smokeHere,
      'atTerminal': atTerminal,
      if (emails != null)
        'emails': emails?.toJson(valueToJson: (v) => v.toJson()),
      if (computers != null)
        'computers': computers?.toJson(valueToJson: (v) => v.toJson()),
      if (badges != null)
        'badges': badges?.toJson(valueToJson: (v) => v.toJson()),
      if (walkTimes != null)
        'walkTimes': walkTimes?.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'EvacueePanel',
      'smokeHere': smokeHere,
      'atTerminal': atTerminal,
      if (emails != null)
        'emails': emails?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (computers != null)
        'computers': computers?.toJson(
          valueToJson: (v) => v.toJsonForProtocol(),
        ),
      if (badges != null)
        'badges': badges?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (walkTimes != null)
        'walkTimes': walkTimes?.toJson(
          valueToJson: (v) => v.toJsonForProtocol(),
        ),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _EvacueePanelImpl extends EvacueePanel {
  _EvacueePanelImpl({
    required double smokeHere,
    required bool atTerminal,
    List<_ivrqznpt.EmailClue>? emails,
    List<_ihdaye47.ComputerClue>? computers,
    List<_ibvceds4.BadgeClue>? badges,
    List<_i711mto9.WalkTime>? walkTimes,
  }) : super._(
         smokeHere: smokeHere,
         atTerminal: atTerminal,
         emails: emails,
         computers: computers,
         badges: badges,
         walkTimes: walkTimes,
       );

  /// Returns a shallow copy of this [EvacueePanel]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  EvacueePanel copyWith({
    double? smokeHere,
    bool? atTerminal,
    List<_ivrqznpt.EmailClue>? emails =
        const _isc.$UndefinedList<_ivrqznpt.EmailClue>(),
    List<_ihdaye47.ComputerClue>? computers =
        const _isc.$UndefinedList<_ihdaye47.ComputerClue>(),
    List<_ibvceds4.BadgeClue>? badges =
        const _isc.$UndefinedList<_ibvceds4.BadgeClue>(),
    List<_i711mto9.WalkTime>? walkTimes =
        const _isc.$UndefinedList<_i711mto9.WalkTime>(),
  }) {
    return EvacueePanel(
      smokeHere: smokeHere ?? this.smokeHere,
      atTerminal: atTerminal ?? this.atTerminal,
      emails: emails is _isc.UndefinedSentinel
          ? this.emails?.map((e0) => e0.copyWith()).toList()
          : emails,
      computers: computers is _isc.UndefinedSentinel
          ? this.computers?.map((e0) => e0.copyWith()).toList()
          : computers,
      badges: badges is _isc.UndefinedSentinel
          ? this.badges?.map((e0) => e0.copyWith()).toList()
          : badges,
      walkTimes: walkTimes is _isc.UndefinedSentinel
          ? this.walkTimes?.map((e0) => e0.copyWith()).toList()
          : walkTimes,
    );
  }
}
