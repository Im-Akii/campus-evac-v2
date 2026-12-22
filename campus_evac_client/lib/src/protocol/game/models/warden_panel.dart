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
import '../../game/models/entry_row.dart' as _itce43i8;
import '../../game/models/traffic_row.dart' as _i24f939r;

/// Only ever sent to the warden.
abstract class WardenPanel
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  WardenPanel._({
    required this.smokeByRoom,
    this.staffDomains,
    this.traffic,
    this.entries,
  });

  factory WardenPanel({
    required Map<String, double> smokeByRoom,
    List<String>? staffDomains,
    List<_i24f939r.TrafficRow>? traffic,
    List<_itce43i8.EntryRow>? entries,
  }) = _WardenPanelImpl;

  factory WardenPanel.fromJson(Map<String, dynamic> jsonSerialization) {
    return WardenPanel(
      smokeByRoom: _iec0wnde.Protocol().deserialize<Map<String, double>>(
        jsonSerialization['smokeByRoom'],
      ),
      staffDomains: jsonSerialization['staffDomains'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<String>>(
              jsonSerialization['staffDomains'],
            ),
      traffic: jsonSerialization['traffic'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<_i24f939r.TrafficRow>>(
              jsonSerialization['traffic'],
            ),
      entries: jsonSerialization['entries'] == null
          ? null
          : _iec0wnde.Protocol().deserialize<List<_itce43i8.EntryRow>>(
              jsonSerialization['entries'],
            ),
    );
  }

  Map<String, double> smokeByRoom;

  List<String>? staffDomains;

  List<_i24f939r.TrafficRow>? traffic;

  List<_itce43i8.EntryRow>? entries;

  /// Returns a shallow copy of this [WardenPanel]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  WardenPanel copyWith({
    Map<String, double>? smokeByRoom,
    List<String>? staffDomains = const _isc.$UndefinedList<String>(),
    List<_i24f939r.TrafficRow>? traffic =
        const _isc.$UndefinedList<_i24f939r.TrafficRow>(),
    List<_itce43i8.EntryRow>? entries =
        const _isc.$UndefinedList<_itce43i8.EntryRow>(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'WardenPanel',
      'smokeByRoom': smokeByRoom.toJson(),
      if (staffDomains != null) 'staffDomains': staffDomains?.toJson(),
      if (traffic != null)
        'traffic': traffic?.toJson(valueToJson: (v) => v.toJson()),
      if (entries != null)
        'entries': entries?.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'WardenPanel',
      'smokeByRoom': smokeByRoom.toJson(),
      if (staffDomains != null) 'staffDomains': staffDomains?.toJson(),
      if (traffic != null)
        'traffic': traffic?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (entries != null)
        'entries': entries?.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _WardenPanelImpl extends WardenPanel {
  _WardenPanelImpl({
    required Map<String, double> smokeByRoom,
    List<String>? staffDomains,
    List<_i24f939r.TrafficRow>? traffic,
    List<_itce43i8.EntryRow>? entries,
  }) : super._(
         smokeByRoom: smokeByRoom,
         staffDomains: staffDomains,
         traffic: traffic,
         entries: entries,
       );

  /// Returns a shallow copy of this [WardenPanel]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  WardenPanel copyWith({
    Map<String, double>? smokeByRoom,
    List<String>? staffDomains = const _isc.$UndefinedList<String>(),
    List<_i24f939r.TrafficRow>? traffic =
        const _isc.$UndefinedList<_i24f939r.TrafficRow>(),
    List<_itce43i8.EntryRow>? entries =
        const _isc.$UndefinedList<_itce43i8.EntryRow>(),
  }) {
    return WardenPanel(
      smokeByRoom:
          smokeByRoom ??
          this.smokeByRoom.map(
            (
              key0,
              value0,
            ) => MapEntry(
              key0,
              value0,
            ),
          ),
      staffDomains: staffDomains is _isc.UndefinedSentinel
          ? this.staffDomains?.map((e0) => e0).toList()
          : staffDomains,
      traffic: traffic is _isc.UndefinedSentinel
          ? this.traffic?.map((e0) => e0.copyWith()).toList()
          : traffic,
      entries: entries is _isc.UndefinedSentinel
          ? this.entries?.map((e0) => e0.copyWith()).toList()
          : entries,
    );
  }
}
