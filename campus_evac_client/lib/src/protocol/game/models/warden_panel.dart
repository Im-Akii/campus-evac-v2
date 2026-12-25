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
import '../../game/models/access_card.dart' as _imfu1xkf;
import '../../game/models/access_point.dart' as _i2h9jp6b;
import '../../game/models/account_row.dart' as _ia0v0yw1;
import '../../game/models/badge_sighting.dart' as _it47xym1;
import '../../game/models/staff_contact.dart' as _i76klao3;
import '../../game/models/traffic_row.dart' as _i24f939r;

/// Only ever sent to the warden.
abstract class WardenPanel
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  WardenPanel._({
    required this.targets,
    this.cards,
    this.trustedDomains,
    this.traffic,
    this.sightings,
    this.attackBegan,
    this.accounts,
    this.contacts,
    this.accessPoints,
    this.suspects,
    this.cleared,
    this.fakeMessage,
  });

  factory WardenPanel({
    required List<String> targets,
    List<_imfu1xkf.AccessCard>? cards,
    List<String>? trustedDomains,
    List<_i24f939r.TrafficRow>? traffic,
    List<_it47xym1.BadgeSighting>? sightings,
    String? attackBegan,
    List<_ia0v0yw1.AccountRow>? accounts,
    List<_i76klao3.StaffContact>? contacts,
    List<_i2h9jp6b.AccessPoint>? accessPoints,
    List<String>? suspects,
    List<String>? cleared,
    String? fakeMessage,
  }) = _WardenPanelImpl;

  factory WardenPanel.fromJson(Map<String, dynamic> jsonSerialization) {
    return WardenPanel(
      targets: _iec0wnde.Protocol().deserialize<List<String>>(
        jsonSerialization['targets'],
      ),
      cards: jsonSerialization['cards'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<_imfu1xkf.AccessCard>>(
              jsonSerialization['cards'],
            ),
      trustedDomains: jsonSerialization['trustedDomains'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<String>>(
              jsonSerialization['trustedDomains'],
            ),
      traffic: jsonSerialization['traffic'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<_i24f939r.TrafficRow>>(
              jsonSerialization['traffic'],
            ),
      sightings: jsonSerialization['sightings'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<_it47xym1.BadgeSighting>>(
              jsonSerialization['sightings'],
            ),
      attackBegan: jsonSerialization['attackBegan'] as String?,
      accounts: jsonSerialization['accounts'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<_ia0v0yw1.AccountRow>>(
              jsonSerialization['accounts'],
            ),
      contacts: jsonSerialization['contacts'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<_i76klao3.StaffContact>>(
              jsonSerialization['contacts'],
            ),
      accessPoints: jsonSerialization['accessPoints'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<_i2h9jp6b.AccessPoint>>(
              jsonSerialization['accessPoints'],
            ),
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
      fakeMessage: jsonSerialization['fakeMessage'] as String?,
    );
  }

  /// Everything the warden can authorize in this room. The app cannot tell from
  /// this which one is right, or which one the evacuee has chosen.
  List<String> targets;

  List<_imfu1xkf.AccessCard>? cards;

  List<String>? trustedDomains;

  List<_i24f939r.TrafficRow>? traffic;

  List<_it47xym1.BadgeSighting>? sightings;

  /// When the attack began, such as 14:05.
  String? attackBegan;

  List<_ia0v0yw1.AccountRow>? accounts;

  List<_i76klao3.StaffContact>? contacts;

  List<_i2h9jp6b.AccessPoint>? accessPoints;

  List<String>? suspects;

  List<String>? cleared;

  /// What a message says the partner chose. It comes from the hacker, and it is
  /// never true.
  String? fakeMessage;

  /// Returns a shallow copy of this [WardenPanel]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  WardenPanel copyWith({
    List<String>? targets,
    List<_imfu1xkf.AccessCard>? cards =
        const _isc.$UndefinedList<_imfu1xkf.AccessCard>(),
    List<String>? trustedDomains = const _isc.$UndefinedList<String>(),
    List<_i24f939r.TrafficRow>? traffic =
        const _isc.$UndefinedList<_i24f939r.TrafficRow>(),
    List<_it47xym1.BadgeSighting>? sightings =
        const _isc.$UndefinedList<_it47xym1.BadgeSighting>(),
    String? attackBegan,
    List<_ia0v0yw1.AccountRow>? accounts =
        const _isc.$UndefinedList<_ia0v0yw1.AccountRow>(),
    List<_i76klao3.StaffContact>? contacts =
        const _isc.$UndefinedList<_i76klao3.StaffContact>(),
    List<_i2h9jp6b.AccessPoint>? accessPoints =
        const _isc.$UndefinedList<_i2h9jp6b.AccessPoint>(),
    List<String>? suspects = const _isc.$UndefinedList<String>(),
    List<String>? cleared = const _isc.$UndefinedList<String>(),
    String? fakeMessage,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'WardenPanel',
      'targets': targets.toJson(),
      if (cards != null) 'cards': cards?.toJson(valueToJson: (v) => v.toJson()),
      if (trustedDomains != null) 'trustedDomains': trustedDomains?.toJson(),
      if (traffic != null)
        'traffic': traffic?.toJson(valueToJson: (v) => v.toJson()),
      if (sightings != null)
        'sightings': sightings?.toJson(valueToJson: (v) => v.toJson()),
      if (attackBegan != null) 'attackBegan': attackBegan,
      if (accounts != null)
        'accounts': accounts?.toJson(valueToJson: (v) => v.toJson()),
      if (contacts != null)
        'contacts': contacts?.toJson(valueToJson: (v) => v.toJson()),
      if (accessPoints != null)
        'accessPoints': accessPoints?.toJson(valueToJson: (v) => v.toJson()),
      if (suspects != null) 'suspects': suspects?.toJson(),
      if (cleared != null) 'cleared': cleared?.toJson(),
      if (fakeMessage != null) 'fakeMessage': fakeMessage,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'WardenPanel',
      'targets': targets.toJson(),
      if (cards != null)
        'cards': cards?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (trustedDomains != null) 'trustedDomains': trustedDomains?.toJson(),
      if (traffic != null)
        'traffic': traffic?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (sightings != null)
        'sightings': sightings?.toJson(
          valueToJson: (v) => v.toJsonForProtocol(),
        ),
      if (attackBegan != null) 'attackBegan': attackBegan,
      if (accounts != null)
        'accounts': accounts?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (contacts != null)
        'contacts': contacts?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (accessPoints != null)
        'accessPoints': accessPoints?.toJson(
          valueToJson: (v) => v.toJsonForProtocol(),
        ),
      if (suspects != null) 'suspects': suspects?.toJson(),
      if (cleared != null) 'cleared': cleared?.toJson(),
      if (fakeMessage != null) 'fakeMessage': fakeMessage,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _WardenPanelImpl extends WardenPanel {
  _WardenPanelImpl({
    required List<String> targets,
    List<_imfu1xkf.AccessCard>? cards,
    List<String>? trustedDomains,
    List<_i24f939r.TrafficRow>? traffic,
    List<_it47xym1.BadgeSighting>? sightings,
    String? attackBegan,
    List<_ia0v0yw1.AccountRow>? accounts,
    List<_i76klao3.StaffContact>? contacts,
    List<_i2h9jp6b.AccessPoint>? accessPoints,
    List<String>? suspects,
    List<String>? cleared,
    String? fakeMessage,
  }) : super._(
         targets: targets,
         cards: cards,
         trustedDomains: trustedDomains,
         traffic: traffic,
         sightings: sightings,
         attackBegan: attackBegan,
         accounts: accounts,
         contacts: contacts,
         accessPoints: accessPoints,
         suspects: suspects,
         cleared: cleared,
         fakeMessage: fakeMessage,
       );

  /// Returns a shallow copy of this [WardenPanel]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  WardenPanel copyWith({
    List<String>? targets,
    List<_imfu1xkf.AccessCard>? cards =
        const _isc.$UndefinedList<_imfu1xkf.AccessCard>(),
    List<String>? trustedDomains = const _isc.$UndefinedList<String>(),
    List<_i24f939r.TrafficRow>? traffic =
        const _isc.$UndefinedList<_i24f939r.TrafficRow>(),
    List<_it47xym1.BadgeSighting>? sightings =
        const _isc.$UndefinedList<_it47xym1.BadgeSighting>(),
    Object? attackBegan = _Undefined,
    List<_ia0v0yw1.AccountRow>? accounts =
        const _isc.$UndefinedList<_ia0v0yw1.AccountRow>(),
    List<_i76klao3.StaffContact>? contacts =
        const _isc.$UndefinedList<_i76klao3.StaffContact>(),
    List<_i2h9jp6b.AccessPoint>? accessPoints =
        const _isc.$UndefinedList<_i2h9jp6b.AccessPoint>(),
    List<String>? suspects = const _isc.$UndefinedList<String>(),
    List<String>? cleared = const _isc.$UndefinedList<String>(),
    Object? fakeMessage = _Undefined,
  }) {
    return WardenPanel(
      targets: targets ?? this.targets.map((e0) => e0).toList(),
      cards: cards is _isc.UndefinedSentinel
          ? this.cards?.map((e0) => e0.copyWith()).toList()
          : cards,
      trustedDomains: trustedDomains is _isc.UndefinedSentinel
          ? this.trustedDomains?.map((e0) => e0).toList()
          : trustedDomains,
      traffic: traffic is _isc.UndefinedSentinel
          ? this.traffic?.map((e0) => e0.copyWith()).toList()
          : traffic,
      sightings: sightings is _isc.UndefinedSentinel
          ? this.sightings?.map((e0) => e0.copyWith()).toList()
          : sightings,
      attackBegan: attackBegan is String? ? attackBegan : this.attackBegan,
      accounts: accounts is _isc.UndefinedSentinel
          ? this.accounts?.map((e0) => e0.copyWith()).toList()
          : accounts,
      contacts: contacts is _isc.UndefinedSentinel
          ? this.contacts?.map((e0) => e0.copyWith()).toList()
          : contacts,
      accessPoints: accessPoints is _isc.UndefinedSentinel
          ? this.accessPoints?.map((e0) => e0.copyWith()).toList()
          : accessPoints,
      suspects: suspects is _isc.UndefinedSentinel
          ? this.suspects?.map((e0) => e0).toList()
          : suspects,
      cleared: cleared is _isc.UndefinedSentinel
          ? this.cleared?.map((e0) => e0).toList()
          : cleared,
      fakeMessage: fakeMessage is String? ? fakeMessage : this.fakeMessage,
    );
  }
}
