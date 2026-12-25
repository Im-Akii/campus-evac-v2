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
import '../../game/models/announcement_clue.dart' as _iegxtbdc;
import '../../game/models/badge_clue.dart' as _ibvceds4;
import '../../game/models/computer_clue.dart' as _ihdaye47;
import '../../game/models/drive_clue.dart' as _i6upxswh;
import '../../game/models/duty_row.dart' as _ivfmbjqe;
import '../../game/models/email_clue.dart' as _ivrqznpt;
import '../../game/models/network_clue.dart' as _iama230g;
import '../../game/models/route_time.dart' as _i3a7qrum;

/// Only ever sent to the evacuee. Clues are left out until the evacuee stands
/// near the device that shows them.
abstract class EvacueePanel
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  EvacueePanel._({
    this.cardId,
    this.chosen,
    this.emails,
    this.computers,
    this.badges,
    this.routes,
    this.drives,
    this.duties,
    this.announcements,
    this.networks,
    this.gateCode,
    this.suspects,
    this.cleared,
  });

  factory EvacueePanel({
    String? cardId,
    String? chosen,
    List<_ivrqznpt.EmailClue>? emails,
    List<_ihdaye47.ComputerClue>? computers,
    List<_ibvceds4.BadgeClue>? badges,
    List<_i3a7qrum.RouteTime>? routes,
    List<_i6upxswh.DriveClue>? drives,
    List<_ivfmbjqe.DutyRow>? duties,
    List<_iegxtbdc.AnnouncementClue>? announcements,
    List<_iama230g.NetworkClue>? networks,
    String? gateCode,
    List<String>? suspects,
    List<String>? cleared,
  }) = _EvacueePanelImpl;

  factory EvacueePanel.fromJson(Map<String, dynamic> jsonSerialization) {
    return EvacueePanel(
      cardId: jsonSerialization['cardId'] as String?,
      chosen: jsonSerialization['chosen'] as String?,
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
      routes: jsonSerialization['routes'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<_i3a7qrum.RouteTime>>(
              jsonSerialization['routes'],
            ),
      drives: jsonSerialization['drives'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<_i6upxswh.DriveClue>>(
              jsonSerialization['drives'],
            ),
      duties: jsonSerialization['duties'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<_ivfmbjqe.DutyRow>>(
              jsonSerialization['duties'],
            ),
      announcements: jsonSerialization['announcements'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<_iegxtbdc.AnnouncementClue>>(
              jsonSerialization['announcements'],
            ),
      networks: jsonSerialization['networks'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<_iama230g.NetworkClue>>(
              jsonSerialization['networks'],
            ),
      gateCode: jsonSerialization['gateCode'] as String?,
      suspects: jsonSerialization['suspects'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<String>>(
              jsonSerialization['suspects'],
            ),
      cleared: jsonSerialization['cleared'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<String>>(
              jsonSerialization['cleared'],
            ),
    );
  }

  /// The number printed on the access card, once it has been picked up.
  String? cardId;

  /// What the evacuee has acted on, while it waits for the warden.
  String? chosen;

  List<_ivrqznpt.EmailClue>? emails;

  List<_ihdaye47.ComputerClue>? computers;

  List<_ibvceds4.BadgeClue>? badges;

  List<_i3a7qrum.RouteTime>? routes;

  List<_i6upxswh.DriveClue>? drives;

  List<_ivfmbjqe.DutyRow>? duties;

  List<_iegxtbdc.AnnouncementClue>? announcements;

  List<_iama230g.NetworkClue>? networks;

  /// The digits on the gate that locked again.
  String? gateCode;

  /// Everybody who may have lost their account, and whom this player's own
  /// logs clear. The warden's logs clear others.
  List<String>? suspects;

  List<String>? cleared;

  /// Returns a shallow copy of this [EvacueePanel]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  EvacueePanel copyWith({
    String? cardId,
    String? chosen,
    List<_ivrqznpt.EmailClue>? emails =
        const _isc.$UndefinedList<_ivrqznpt.EmailClue>(),
    List<_ihdaye47.ComputerClue>? computers =
        const _isc.$UndefinedList<_ihdaye47.ComputerClue>(),
    List<_ibvceds4.BadgeClue>? badges =
        const _isc.$UndefinedList<_ibvceds4.BadgeClue>(),
    List<_i3a7qrum.RouteTime>? routes =
        const _isc.$UndefinedList<_i3a7qrum.RouteTime>(),
    List<_i6upxswh.DriveClue>? drives =
        const _isc.$UndefinedList<_i6upxswh.DriveClue>(),
    List<_ivfmbjqe.DutyRow>? duties =
        const _isc.$UndefinedList<_ivfmbjqe.DutyRow>(),
    List<_iegxtbdc.AnnouncementClue>? announcements =
        const _isc.$UndefinedList<_iegxtbdc.AnnouncementClue>(),
    List<_iama230g.NetworkClue>? networks =
        const _isc.$UndefinedList<_iama230g.NetworkClue>(),
    String? gateCode,
    List<String>? suspects = const _isc.$UndefinedList<String>(),
    List<String>? cleared = const _isc.$UndefinedList<String>(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'EvacueePanel',
      if (cardId != null) 'cardId': cardId,
      if (chosen != null) 'chosen': chosen,
      if (emails != null)
        'emails': emails?.toJson(valueToJson: (v) => v.toJson()),
      if (computers != null)
        'computers': computers?.toJson(valueToJson: (v) => v.toJson()),
      if (badges != null)
        'badges': badges?.toJson(valueToJson: (v) => v.toJson()),
      if (routes != null)
        'routes': routes?.toJson(valueToJson: (v) => v.toJson()),
      if (drives != null)
        'drives': drives?.toJson(valueToJson: (v) => v.toJson()),
      if (duties != null)
        'duties': duties?.toJson(valueToJson: (v) => v.toJson()),
      if (announcements != null)
        'announcements': announcements?.toJson(valueToJson: (v) => v.toJson()),
      if (networks != null)
        'networks': networks?.toJson(valueToJson: (v) => v.toJson()),
      if (gateCode != null) 'gateCode': gateCode,
      if (suspects != null) 'suspects': suspects?.toJson(),
      if (cleared != null) 'cleared': cleared?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'EvacueePanel',
      if (cardId != null) 'cardId': cardId,
      if (chosen != null) 'chosen': chosen,
      if (emails != null)
        'emails': emails?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (computers != null)
        'computers': computers?.toJson(
          valueToJson: (v) => v.toJsonForProtocol(),
        ),
      if (badges != null)
        'badges': badges?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (routes != null)
        'routes': routes?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (drives != null)
        'drives': drives?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (duties != null)
        'duties': duties?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (announcements != null)
        'announcements': announcements?.toJson(
          valueToJson: (v) => v.toJsonForProtocol(),
        ),
      if (networks != null)
        'networks': networks?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (gateCode != null) 'gateCode': gateCode,
      if (suspects != null) 'suspects': suspects?.toJson(),
      if (cleared != null) 'cleared': cleared?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _EvacueePanelImpl extends EvacueePanel {
  _EvacueePanelImpl({
    String? cardId,
    String? chosen,
    List<_ivrqznpt.EmailClue>? emails,
    List<_ihdaye47.ComputerClue>? computers,
    List<_ibvceds4.BadgeClue>? badges,
    List<_i3a7qrum.RouteTime>? routes,
    List<_i6upxswh.DriveClue>? drives,
    List<_ivfmbjqe.DutyRow>? duties,
    List<_iegxtbdc.AnnouncementClue>? announcements,
    List<_iama230g.NetworkClue>? networks,
    String? gateCode,
    List<String>? suspects,
    List<String>? cleared,
  }) : super._(
         cardId: cardId,
         chosen: chosen,
         emails: emails,
         computers: computers,
         badges: badges,
         routes: routes,
         drives: drives,
         duties: duties,
         announcements: announcements,
         networks: networks,
         gateCode: gateCode,
         suspects: suspects,
         cleared: cleared,
       );

  /// Returns a shallow copy of this [EvacueePanel]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  EvacueePanel copyWith({
    Object? cardId = _Undefined,
    Object? chosen = _Undefined,
    List<_ivrqznpt.EmailClue>? emails =
        const _isc.$UndefinedList<_ivrqznpt.EmailClue>(),
    List<_ihdaye47.ComputerClue>? computers =
        const _isc.$UndefinedList<_ihdaye47.ComputerClue>(),
    List<_ibvceds4.BadgeClue>? badges =
        const _isc.$UndefinedList<_ibvceds4.BadgeClue>(),
    List<_i3a7qrum.RouteTime>? routes =
        const _isc.$UndefinedList<_i3a7qrum.RouteTime>(),
    List<_i6upxswh.DriveClue>? drives =
        const _isc.$UndefinedList<_i6upxswh.DriveClue>(),
    List<_ivfmbjqe.DutyRow>? duties =
        const _isc.$UndefinedList<_ivfmbjqe.DutyRow>(),
    List<_iegxtbdc.AnnouncementClue>? announcements =
        const _isc.$UndefinedList<_iegxtbdc.AnnouncementClue>(),
    List<_iama230g.NetworkClue>? networks =
        const _isc.$UndefinedList<_iama230g.NetworkClue>(),
    Object? gateCode = _Undefined,
    List<String>? suspects = const _isc.$UndefinedList<String>(),
    List<String>? cleared = const _isc.$UndefinedList<String>(),
  }) {
    return EvacueePanel(
      cardId: cardId is String? ? cardId : this.cardId,
      chosen: chosen is String? ? chosen : this.chosen,
      emails: emails is _isc.UndefinedSentinel
          ? this.emails?.map((e0) => e0.copyWith()).toList()
          : emails,
      computers: computers is _isc.UndefinedSentinel
          ? this.computers?.map((e0) => e0.copyWith()).toList()
          : computers,
      badges: badges is _isc.UndefinedSentinel
          ? this.badges?.map((e0) => e0.copyWith()).toList()
          : badges,
      routes: routes is _isc.UndefinedSentinel
          ? this.routes?.map((e0) => e0.copyWith()).toList()
          : routes,
      drives: drives is _isc.UndefinedSentinel
          ? this.drives?.map((e0) => e0.copyWith()).toList()
          : drives,
      duties: duties is _isc.UndefinedSentinel
          ? this.duties?.map((e0) => e0.copyWith()).toList()
          : duties,
      announcements: announcements is _isc.UndefinedSentinel
          ? this.announcements?.map((e0) => e0.copyWith()).toList()
          : announcements,
      networks: networks is _isc.UndefinedSentinel
          ? this.networks?.map((e0) => e0.copyWith()).toList()
          : networks,
      gateCode: gateCode is String? ? gateCode : this.gateCode,
      suspects: suspects is _isc.UndefinedSentinel
          ? this.suspects?.map((e0) => e0).toList()
          : suspects,
      cleared: cleared is _isc.UndefinedSentinel
          ? this.cleared?.map((e0) => e0).toList()
          : cleared,
    );
  }
}
