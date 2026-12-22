/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: dead_code, unnecessary_type_check

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod/protocol.dart' as _isp;
import 'package:serverpod/serverpod.dart' as _is;
import 'game/models/badge_clue.dart' as _im4thxnc;
import 'game/models/computer_clue.dart' as _ionmvqkc;
import 'game/models/email_clue.dart' as _i5m5m0b3;
import 'game/models/entry_row.dart' as _ij7r3sz8;
import 'game/models/evacuee_panel.dart' as _ieqdog8n;
import 'game/models/game_exception.dart' as _ilqtzmkd;
import 'game/models/game_phase.dart' as _iqvgpn22;
import 'game/models/game_result.dart' as _i7v21pis;
import 'game/models/game_view.dart' as _itf7rpw0;
import 'game/models/input_type.dart' as _iu31mge8;
import 'game/models/player_input.dart' as _i2lawo63;
import 'game/models/player_role.dart' as _izprdf8z;
import 'game/models/seat_ticket.dart' as _im9dtru2;
import 'game/models/traffic_row.dart' as _ileok0r1;
import 'game/models/walk_time.dart' as _i59tzzcv;
import 'game/models/warden_panel.dart' as _ii36jw3w;
export 'game/models/badge_clue.dart';
export 'game/models/computer_clue.dart';
export 'game/models/email_clue.dart';
export 'game/models/entry_row.dart';
export 'game/models/evacuee_panel.dart';
export 'game/models/game_exception.dart';
export 'game/models/game_phase.dart';
export 'game/models/game_result.dart';
export 'game/models/game_view.dart';
export 'game/models/input_type.dart';
export 'game/models/player_input.dart';
export 'game/models/player_role.dart';
export 'game/models/seat_ticket.dart';
export 'game/models/traffic_row.dart';
export 'game/models/walk_time.dart';
export 'game/models/warden_panel.dart';

class Protocol extends _is.DatabaseSerializationManager
    implements _is.DatabaseProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._();

  @override
  _is.ProtocolDeserialization get deserializationMetadata =>
      _is.ProtocolDeserialization.cached(
        this,
        types: const [
          _is.getType<_im4thxnc.BadgeClue>,
          _is.getType<_ionmvqkc.ComputerClue>,
          _is.getType<_i5m5m0b3.EmailClue>,
          _is.getType<_ij7r3sz8.EntryRow>,
          _is.getType<_ieqdog8n.EvacueePanel>,
          _is.getType<_ilqtzmkd.GameException>,
          _is.getType<_iqvgpn22.GamePhase>,
          _is.getType<_i7v21pis.GameResult>,
          _is.getType<_itf7rpw0.GameView>,
          _is.getType<_iu31mge8.InputType>,
          _is.getType<_i2lawo63.PlayerInput>,
          _is.getType<_izprdf8z.PlayerRole>,
          _is.getType<_im9dtru2.SeatTicket>,
          _is.getType<_ileok0r1.TrafficRow>,
          _is.getType<_i59tzzcv.WalkTime>,
          _is.getType<_ii36jw3w.WardenPanel>,
          _is.getType<_im4thxnc.BadgeClue?>,
          _is.getType<_ionmvqkc.ComputerClue?>,
          _is.getType<_i5m5m0b3.EmailClue?>,
          _is.getType<_ij7r3sz8.EntryRow?>,
          _is.getType<_ieqdog8n.EvacueePanel?>,
          _is.getType<_ilqtzmkd.GameException?>,
          _is.getType<_iqvgpn22.GamePhase?>,
          _is.getType<_i7v21pis.GameResult?>,
          _is.getType<_itf7rpw0.GameView?>,
          _is.getType<_iu31mge8.InputType?>,
          _is.getType<_i2lawo63.PlayerInput?>,
          _is.getType<_izprdf8z.PlayerRole?>,
          _is.getType<_im9dtru2.SeatTicket?>,
          _is.getType<_ileok0r1.TrafficRow?>,
          _is.getType<_i59tzzcv.WalkTime?>,
          _is.getType<_ii36jw3w.WardenPanel?>,
          _is.getType<List<_i5m5m0b3.EmailClue>>,
          _is.getType<List<_i5m5m0b3.EmailClue>?>,
          _is.getType<List<_ionmvqkc.ComputerClue>>,
          _is.getType<List<_ionmvqkc.ComputerClue>?>,
          _is.getType<List<_im4thxnc.BadgeClue>>,
          _is.getType<List<_im4thxnc.BadgeClue>?>,
          _is.getType<List<_i59tzzcv.WalkTime>>,
          _is.getType<List<_i59tzzcv.WalkTime>?>,
          _is.getType<List<String>>,
          _is.getType<Map<String, double>>,
          _is.getType<List<String>?>,
          _is.getType<List<_ileok0r1.TrafficRow>>,
          _is.getType<List<_ileok0r1.TrafficRow>?>,
          _is.getType<List<_ij7r3sz8.EntryRow>>,
          _is.getType<List<_ij7r3sz8.EntryRow>?>,
        ],
        modules: const [_isp.Protocol.new],
        classNames: const [
          'BadgeClue',
          'ComputerClue',
          'EmailClue',
          'EntryRow',
          'EvacueePanel',
          'GameException',
          'GamePhase',
          'GameResult',
          'GameView',
          'InputType',
          'PlayerInput',
          'PlayerRole',
          'SeatTicket',
          'TrafficRow',
          'WalkTime',
          'WardenPanel',
        ],
      );

  static List<_isp.TableDefinition> get targetTableDefinitions => [
    ..._ownTableDefinitions,
    ..._isp.Protocol.targetTableDefinitions,
  ];

  static List<_isp.TableDefinition> get _ownTableDefinitions => [];

  static String? getClassNameFromObjectJson(dynamic data) =>
      _is.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _is.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _is.DeserializationClassNameNotFoundException catch (_) {
        // If the className is not recognized (e.g., older client receiving
        // data with a new subtype), fall back to deserializing without the
        // className, using the expected type T.
      }
    }

    if (t == _im4thxnc.BadgeClue) {
      return _im4thxnc.BadgeClue.fromJson(data) as T;
    }
    if (t == _ionmvqkc.ComputerClue) {
      return _ionmvqkc.ComputerClue.fromJson(data) as T;
    }
    if (t == _i5m5m0b3.EmailClue) {
      return _i5m5m0b3.EmailClue.fromJson(data) as T;
    }
    if (t == _ij7r3sz8.EntryRow) {
      return _ij7r3sz8.EntryRow.fromJson(data) as T;
    }
    if (t == _ieqdog8n.EvacueePanel) {
      return _ieqdog8n.EvacueePanel.fromJson(data) as T;
    }
    if (t == _ilqtzmkd.GameException) {
      return _ilqtzmkd.GameException.fromJson(data) as T;
    }
    if (t == _iqvgpn22.GamePhase) {
      return _iqvgpn22.GamePhase.fromJson(data) as T;
    }
    if (t == _i7v21pis.GameResult) {
      return _i7v21pis.GameResult.fromJson(data) as T;
    }
    if (t == _itf7rpw0.GameView) {
      return _itf7rpw0.GameView.fromJson(data) as T;
    }
    if (t == _iu31mge8.InputType) {
      return _iu31mge8.InputType.fromJson(data) as T;
    }
    if (t == _i2lawo63.PlayerInput) {
      return _i2lawo63.PlayerInput.fromJson(data) as T;
    }
    if (t == _izprdf8z.PlayerRole) {
      return _izprdf8z.PlayerRole.fromJson(data) as T;
    }
    if (t == _im9dtru2.SeatTicket) {
      return _im9dtru2.SeatTicket.fromJson(data) as T;
    }
    if (t == _ileok0r1.TrafficRow) {
      return _ileok0r1.TrafficRow.fromJson(data) as T;
    }
    if (t == _i59tzzcv.WalkTime) {
      return _i59tzzcv.WalkTime.fromJson(data) as T;
    }
    if (t == _ii36jw3w.WardenPanel) {
      return _ii36jw3w.WardenPanel.fromJson(data) as T;
    }
    if (t == _is.getType<_im4thxnc.BadgeClue?>()) {
      return (data != null ? _im4thxnc.BadgeClue.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ionmvqkc.ComputerClue?>()) {
      return (data != null ? _ionmvqkc.ComputerClue.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i5m5m0b3.EmailClue?>()) {
      return (data != null ? _i5m5m0b3.EmailClue.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ij7r3sz8.EntryRow?>()) {
      return (data != null ? _ij7r3sz8.EntryRow.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ieqdog8n.EvacueePanel?>()) {
      return (data != null ? _ieqdog8n.EvacueePanel.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ilqtzmkd.GameException?>()) {
      return (data != null ? _ilqtzmkd.GameException.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iqvgpn22.GamePhase?>()) {
      return (data != null ? _iqvgpn22.GamePhase.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i7v21pis.GameResult?>()) {
      return (data != null ? _i7v21pis.GameResult.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_itf7rpw0.GameView?>()) {
      return (data != null ? _itf7rpw0.GameView.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iu31mge8.InputType?>()) {
      return (data != null ? _iu31mge8.InputType.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i2lawo63.PlayerInput?>()) {
      return (data != null ? _i2lawo63.PlayerInput.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_izprdf8z.PlayerRole?>()) {
      return (data != null ? _izprdf8z.PlayerRole.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_im9dtru2.SeatTicket?>()) {
      return (data != null ? _im9dtru2.SeatTicket.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ileok0r1.TrafficRow?>()) {
      return (data != null ? _ileok0r1.TrafficRow.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i59tzzcv.WalkTime?>()) {
      return (data != null ? _i59tzzcv.WalkTime.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ii36jw3w.WardenPanel?>()) {
      return (data != null ? _ii36jw3w.WardenPanel.fromJson(data) : null) as T;
    }
    if (t == List<_i5m5m0b3.EmailClue>) {
      return (data as List)
              .map((e) => deserialize<_i5m5m0b3.EmailClue>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_i5m5m0b3.EmailClue>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_i5m5m0b3.EmailClue>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<_ionmvqkc.ComputerClue>) {
      return (data as List)
              .map((e) => deserialize<_ionmvqkc.ComputerClue>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_ionmvqkc.ComputerClue>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_ionmvqkc.ComputerClue>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<_im4thxnc.BadgeClue>) {
      return (data as List)
              .map((e) => deserialize<_im4thxnc.BadgeClue>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_im4thxnc.BadgeClue>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_im4thxnc.BadgeClue>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<_i59tzzcv.WalkTime>) {
      return (data as List)
              .map((e) => deserialize<_i59tzzcv.WalkTime>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_i59tzzcv.WalkTime>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_i59tzzcv.WalkTime>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toList() as T;
    }
    if (t == Map<String, double>) {
      return (data as Map).map(
            (k, v) => MapEntry(deserialize<String>(k), deserialize<double>(v)),
          )
          as T;
    }
    if (t == _is.getType<List<String>?>()) {
      return (data != null
              ? (data as List).map((e) => deserialize<String>(e)).toList()
              : null)
          as T;
    }
    if (t == List<_ileok0r1.TrafficRow>) {
      return (data as List)
              .map((e) => deserialize<_ileok0r1.TrafficRow>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_ileok0r1.TrafficRow>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_ileok0r1.TrafficRow>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<_ij7r3sz8.EntryRow>) {
      return (data as List)
              .map((e) => deserialize<_ij7r3sz8.EntryRow>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_ij7r3sz8.EntryRow>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_ij7r3sz8.EntryRow>(e))
                    .toList()
              : null)
          as T;
    }
    final modules = deserializationMetadata.modulesForDeserialization(
      t,
      className: rawDataClassName,
    );
    for (final module in modules) {
      try {
        return module.deserialize<T>(data, t);
      } on _is.DeserializationTypeNotFoundException catch (_) {}
    }

    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _im4thxnc.BadgeClue => 'BadgeClue',
      _ionmvqkc.ComputerClue => 'ComputerClue',
      _i5m5m0b3.EmailClue => 'EmailClue',
      _ij7r3sz8.EntryRow => 'EntryRow',
      _ieqdog8n.EvacueePanel => 'EvacueePanel',
      _ilqtzmkd.GameException => 'GameException',
      _iqvgpn22.GamePhase => 'GamePhase',
      _i7v21pis.GameResult => 'GameResult',
      _itf7rpw0.GameView => 'GameView',
      _iu31mge8.InputType => 'InputType',
      _i2lawo63.PlayerInput => 'PlayerInput',
      _izprdf8z.PlayerRole => 'PlayerRole',
      _im9dtru2.SeatTicket => 'SeatTicket',
      _ileok0r1.TrafficRow => 'TrafficRow',
      _i59tzzcv.WalkTime => 'WalkTime',
      _ii36jw3w.WardenPanel => 'WardenPanel',
      _ => null,
    };
  }

  @override
  String? getClassNameForObject(Object? data) {
    String? className = super.getClassNameForObject(data);
    if (className != null) return className;

    if (data is Map<String, dynamic> && data['__className__'] is String) {
      return (data['__className__'] as String).replaceFirst('campus_evac.', '');
    }

    switch (data) {
      case _im4thxnc.BadgeClue():
        return 'BadgeClue';
      case _ionmvqkc.ComputerClue():
        return 'ComputerClue';
      case _i5m5m0b3.EmailClue():
        return 'EmailClue';
      case _ij7r3sz8.EntryRow():
        return 'EntryRow';
      case _ieqdog8n.EvacueePanel():
        return 'EvacueePanel';
      case _ilqtzmkd.GameException():
        return 'GameException';
      case _iqvgpn22.GamePhase():
        return 'GamePhase';
      case _i7v21pis.GameResult():
        return 'GameResult';
      case _itf7rpw0.GameView():
        return 'GameView';
      case _iu31mge8.InputType():
        return 'InputType';
      case _i2lawo63.PlayerInput():
        return 'PlayerInput';
      case _izprdf8z.PlayerRole():
        return 'PlayerRole';
      case _im9dtru2.SeatTicket():
        return 'SeatTicket';
      case _ileok0r1.TrafficRow():
        return 'TrafficRow';
      case _i59tzzcv.WalkTime():
        return 'WalkTime';
      case _ii36jw3w.WardenPanel():
        return 'WardenPanel';
    }
    className = _isp.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.') ? className : 'serverpod.$className';
    }
    return null;
  }

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) {
    var dataClassName = data['className'];
    if (dataClassName is! String) {
      return super.deserializeByClassName(data);
    }
    if (dataClassName == 'BadgeClue') {
      return deserialize<_im4thxnc.BadgeClue>(data['data']);
    }
    if (dataClassName == 'ComputerClue') {
      return deserialize<_ionmvqkc.ComputerClue>(data['data']);
    }
    if (dataClassName == 'EmailClue') {
      return deserialize<_i5m5m0b3.EmailClue>(data['data']);
    }
    if (dataClassName == 'EntryRow') {
      return deserialize<_ij7r3sz8.EntryRow>(data['data']);
    }
    if (dataClassName == 'EvacueePanel') {
      return deserialize<_ieqdog8n.EvacueePanel>(data['data']);
    }
    if (dataClassName == 'GameException') {
      return deserialize<_ilqtzmkd.GameException>(data['data']);
    }
    if (dataClassName == 'GamePhase') {
      return deserialize<_iqvgpn22.GamePhase>(data['data']);
    }
    if (dataClassName == 'GameResult') {
      return deserialize<_i7v21pis.GameResult>(data['data']);
    }
    if (dataClassName == 'GameView') {
      return deserialize<_itf7rpw0.GameView>(data['data']);
    }
    if (dataClassName == 'InputType') {
      return deserialize<_iu31mge8.InputType>(data['data']);
    }
    if (dataClassName == 'PlayerInput') {
      return deserialize<_i2lawo63.PlayerInput>(data['data']);
    }
    if (dataClassName == 'PlayerRole') {
      return deserialize<_izprdf8z.PlayerRole>(data['data']);
    }
    if (dataClassName == 'SeatTicket') {
      return deserialize<_im9dtru2.SeatTicket>(data['data']);
    }
    if (dataClassName == 'TrafficRow') {
      return deserialize<_ileok0r1.TrafficRow>(data['data']);
    }
    if (dataClassName == 'WalkTime') {
      return deserialize<_i59tzzcv.WalkTime>(data['data']);
    }
    if (dataClassName == 'WardenPanel') {
      return deserialize<_ii36jw3w.WardenPanel>(data['data']);
    }
    if (dataClassName.startsWith('serverpod.')) {
      return _isp.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(10),
      });
    }
    return super.deserializeByClassName(data);
  }

  @override
  _is.Table? getTableForType(Type t) {
    {
      var table = _isp.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    return null;
  }

  @override
  List<_isp.TableDefinition> getTargetTableDefinitions() =>
      targetTableDefinitions;

  @override
  List<_isp.TableDefinition> getOwnTableDefinitions() => _ownTableDefinitions;

  @override
  String getModuleName() => 'campus_evac';

  /// Maps any `Record`s known to this [Protocol] to their JSON representation
  ///
  /// Throws in case the record type is not known.
  ///
  /// This method will return `null` (only) for `null` inputs.
  Map<String, dynamic>? mapRecordToJson(Record? record) {
    if (record == null) {
      return null;
    }
    try {
      return _isp.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
