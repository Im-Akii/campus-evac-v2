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
import 'game/models/access_card.dart' as _iirho818;
import 'game/models/access_point.dart' as _igjgia3g;
import 'game/models/account_row.dart' as _inzhj6mh;
import 'game/models/announcement_clue.dart' as _ihg6j5xs;
import 'game/models/badge_clue.dart' as _im4thxnc;
import 'game/models/badge_sighting.dart' as _iikff0c4;
import 'game/models/chat_message.dart' as _ic0a6nkv;
import 'game/models/computer_clue.dart' as _ionmvqkc;
import 'game/models/drive_clue.dart' as _isg6xis8;
import 'game/models/duty_row.dart' as _ivvsatdm;
import 'game/models/email_clue.dart' as _i5m5m0b3;
import 'game/models/evacuee_panel.dart' as _ieqdog8n;
import 'game/models/game_exception.dart' as _ilqtzmkd;
import 'game/models/game_phase.dart' as _iqvgpn22;
import 'game/models/game_result.dart' as _i7v21pis;
import 'game/models/game_view.dart' as _itf7rpw0;
import 'game/models/incident_result.dart' as _i8vri3cs;
import 'game/models/input_type.dart' as _iu31mge8;
import 'game/models/mission_step.dart' as _id4tygpj;
import 'game/models/network_clue.dart' as _ip1fv37o;
import 'game/models/notice.dart' as _i64d2hor;
import 'game/models/player_input.dart' as _i2lawo63;
import 'game/models/player_role.dart' as _izprdf8z;
import 'game/models/route_time.dart' as _ivymw80h;
import 'game/models/score_part.dart' as _iu3rntme;
import 'game/models/seat_ticket.dart' as _im9dtru2;
import 'game/models/staff_contact.dart' as _iiopg6sw;
import 'game/models/traffic_row.dart' as _ileok0r1;
import 'game/models/warden_panel.dart' as _ii36jw3w;
export 'game/models/access_card.dart';
export 'game/models/access_point.dart';
export 'game/models/account_row.dart';
export 'game/models/announcement_clue.dart';
export 'game/models/badge_clue.dart';
export 'game/models/badge_sighting.dart';
export 'game/models/chat_message.dart';
export 'game/models/computer_clue.dart';
export 'game/models/drive_clue.dart';
export 'game/models/duty_row.dart';
export 'game/models/email_clue.dart';
export 'game/models/evacuee_panel.dart';
export 'game/models/game_exception.dart';
export 'game/models/game_phase.dart';
export 'game/models/game_result.dart';
export 'game/models/game_view.dart';
export 'game/models/incident_result.dart';
export 'game/models/input_type.dart';
export 'game/models/mission_step.dart';
export 'game/models/network_clue.dart';
export 'game/models/notice.dart';
export 'game/models/player_input.dart';
export 'game/models/player_role.dart';
export 'game/models/route_time.dart';
export 'game/models/score_part.dart';
export 'game/models/seat_ticket.dart';
export 'game/models/staff_contact.dart';
export 'game/models/traffic_row.dart';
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
          _is.getType<_iirho818.AccessCard>,
          _is.getType<_igjgia3g.AccessPoint>,
          _is.getType<_inzhj6mh.AccountRow>,
          _is.getType<_ihg6j5xs.AnnouncementClue>,
          _is.getType<_im4thxnc.BadgeClue>,
          _is.getType<_iikff0c4.BadgeSighting>,
          _is.getType<_ic0a6nkv.ChatMessage>,
          _is.getType<_ionmvqkc.ComputerClue>,
          _is.getType<_isg6xis8.DriveClue>,
          _is.getType<_ivvsatdm.DutyRow>,
          _is.getType<_i5m5m0b3.EmailClue>,
          _is.getType<_ieqdog8n.EvacueePanel>,
          _is.getType<_ilqtzmkd.GameException>,
          _is.getType<_iqvgpn22.GamePhase>,
          _is.getType<_i7v21pis.GameResult>,
          _is.getType<_itf7rpw0.GameView>,
          _is.getType<_i8vri3cs.IncidentResult>,
          _is.getType<_iu31mge8.InputType>,
          _is.getType<_id4tygpj.MissionStep>,
          _is.getType<_ip1fv37o.NetworkClue>,
          _is.getType<_i64d2hor.Notice>,
          _is.getType<_i2lawo63.PlayerInput>,
          _is.getType<_izprdf8z.PlayerRole>,
          _is.getType<_ivymw80h.RouteTime>,
          _is.getType<_iu3rntme.ScorePart>,
          _is.getType<_im9dtru2.SeatTicket>,
          _is.getType<_iiopg6sw.StaffContact>,
          _is.getType<_ileok0r1.TrafficRow>,
          _is.getType<_ii36jw3w.WardenPanel>,
          _is.getType<_iirho818.AccessCard?>,
          _is.getType<_igjgia3g.AccessPoint?>,
          _is.getType<_inzhj6mh.AccountRow?>,
          _is.getType<_ihg6j5xs.AnnouncementClue?>,
          _is.getType<_im4thxnc.BadgeClue?>,
          _is.getType<_iikff0c4.BadgeSighting?>,
          _is.getType<_ic0a6nkv.ChatMessage?>,
          _is.getType<_ionmvqkc.ComputerClue?>,
          _is.getType<_isg6xis8.DriveClue?>,
          _is.getType<_ivvsatdm.DutyRow?>,
          _is.getType<_i5m5m0b3.EmailClue?>,
          _is.getType<_ieqdog8n.EvacueePanel?>,
          _is.getType<_ilqtzmkd.GameException?>,
          _is.getType<_iqvgpn22.GamePhase?>,
          _is.getType<_i7v21pis.GameResult?>,
          _is.getType<_itf7rpw0.GameView?>,
          _is.getType<_i8vri3cs.IncidentResult?>,
          _is.getType<_iu31mge8.InputType?>,
          _is.getType<_id4tygpj.MissionStep?>,
          _is.getType<_ip1fv37o.NetworkClue?>,
          _is.getType<_i64d2hor.Notice?>,
          _is.getType<_i2lawo63.PlayerInput?>,
          _is.getType<_izprdf8z.PlayerRole?>,
          _is.getType<_ivymw80h.RouteTime?>,
          _is.getType<_iu3rntme.ScorePart?>,
          _is.getType<_im9dtru2.SeatTicket?>,
          _is.getType<_iiopg6sw.StaffContact?>,
          _is.getType<_ileok0r1.TrafficRow?>,
          _is.getType<_ii36jw3w.WardenPanel?>,
          _is.getType<List<String>>,
          _is.getType<List<_i5m5m0b3.EmailClue>>,
          _is.getType<List<_i5m5m0b3.EmailClue>?>,
          _is.getType<List<_ionmvqkc.ComputerClue>>,
          _is.getType<List<_ionmvqkc.ComputerClue>?>,
          _is.getType<List<_im4thxnc.BadgeClue>>,
          _is.getType<List<_im4thxnc.BadgeClue>?>,
          _is.getType<List<_ivymw80h.RouteTime>>,
          _is.getType<List<_ivymw80h.RouteTime>?>,
          _is.getType<List<_isg6xis8.DriveClue>>,
          _is.getType<List<_isg6xis8.DriveClue>?>,
          _is.getType<List<_ivvsatdm.DutyRow>>,
          _is.getType<List<_ivvsatdm.DutyRow>?>,
          _is.getType<List<_ihg6j5xs.AnnouncementClue>>,
          _is.getType<List<_ihg6j5xs.AnnouncementClue>?>,
          _is.getType<List<_ip1fv37o.NetworkClue>>,
          _is.getType<List<_ip1fv37o.NetworkClue>?>,
          _is.getType<List<String>?>,
          _is.getType<List<_iu3rntme.ScorePart>>,
          _is.getType<List<_i8vri3cs.IncidentResult>>,
          _is.getType<Map<String, double>>,
          _is.getType<List<_ic0a6nkv.ChatMessage>>,
          _is.getType<List<_iirho818.AccessCard>>,
          _is.getType<List<_iirho818.AccessCard>?>,
          _is.getType<List<_ileok0r1.TrafficRow>>,
          _is.getType<List<_ileok0r1.TrafficRow>?>,
          _is.getType<List<_iikff0c4.BadgeSighting>>,
          _is.getType<List<_iikff0c4.BadgeSighting>?>,
          _is.getType<List<_inzhj6mh.AccountRow>>,
          _is.getType<List<_inzhj6mh.AccountRow>?>,
          _is.getType<List<_iiopg6sw.StaffContact>>,
          _is.getType<List<_iiopg6sw.StaffContact>?>,
          _is.getType<List<_igjgia3g.AccessPoint>>,
          _is.getType<List<_igjgia3g.AccessPoint>?>,
        ],
        modules: const [_isp.Protocol.new],
        classNames: const [
          'AccessCard',
          'AccessPoint',
          'AccountRow',
          'AnnouncementClue',
          'BadgeClue',
          'BadgeSighting',
          'ChatMessage',
          'ComputerClue',
          'DriveClue',
          'DutyRow',
          'EmailClue',
          'EvacueePanel',
          'GameException',
          'GamePhase',
          'GameResult',
          'GameView',
          'IncidentResult',
          'InputType',
          'MissionStep',
          'NetworkClue',
          'Notice',
          'PlayerInput',
          'PlayerRole',
          'RouteTime',
          'ScorePart',
          'SeatTicket',
          'StaffContact',
          'TrafficRow',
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

    if (t == _iirho818.AccessCard) {
      return _iirho818.AccessCard.fromJson(data) as T;
    }
    if (t == _igjgia3g.AccessPoint) {
      return _igjgia3g.AccessPoint.fromJson(data) as T;
    }
    if (t == _inzhj6mh.AccountRow) {
      return _inzhj6mh.AccountRow.fromJson(data) as T;
    }
    if (t == _ihg6j5xs.AnnouncementClue) {
      return _ihg6j5xs.AnnouncementClue.fromJson(data) as T;
    }
    if (t == _im4thxnc.BadgeClue) {
      return _im4thxnc.BadgeClue.fromJson(data) as T;
    }
    if (t == _iikff0c4.BadgeSighting) {
      return _iikff0c4.BadgeSighting.fromJson(data) as T;
    }
    if (t == _ic0a6nkv.ChatMessage) {
      return _ic0a6nkv.ChatMessage.fromJson(data) as T;
    }
    if (t == _ionmvqkc.ComputerClue) {
      return _ionmvqkc.ComputerClue.fromJson(data) as T;
    }
    if (t == _isg6xis8.DriveClue) {
      return _isg6xis8.DriveClue.fromJson(data) as T;
    }
    if (t == _ivvsatdm.DutyRow) {
      return _ivvsatdm.DutyRow.fromJson(data) as T;
    }
    if (t == _i5m5m0b3.EmailClue) {
      return _i5m5m0b3.EmailClue.fromJson(data) as T;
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
    if (t == _i8vri3cs.IncidentResult) {
      return _i8vri3cs.IncidentResult.fromJson(data) as T;
    }
    if (t == _iu31mge8.InputType) {
      return _iu31mge8.InputType.fromJson(data) as T;
    }
    if (t == _id4tygpj.MissionStep) {
      return _id4tygpj.MissionStep.fromJson(data) as T;
    }
    if (t == _ip1fv37o.NetworkClue) {
      return _ip1fv37o.NetworkClue.fromJson(data) as T;
    }
    if (t == _i64d2hor.Notice) {
      return _i64d2hor.Notice.fromJson(data) as T;
    }
    if (t == _i2lawo63.PlayerInput) {
      return _i2lawo63.PlayerInput.fromJson(data) as T;
    }
    if (t == _izprdf8z.PlayerRole) {
      return _izprdf8z.PlayerRole.fromJson(data) as T;
    }
    if (t == _ivymw80h.RouteTime) {
      return _ivymw80h.RouteTime.fromJson(data) as T;
    }
    if (t == _iu3rntme.ScorePart) {
      return _iu3rntme.ScorePart.fromJson(data) as T;
    }
    if (t == _im9dtru2.SeatTicket) {
      return _im9dtru2.SeatTicket.fromJson(data) as T;
    }
    if (t == _iiopg6sw.StaffContact) {
      return _iiopg6sw.StaffContact.fromJson(data) as T;
    }
    if (t == _ileok0r1.TrafficRow) {
      return _ileok0r1.TrafficRow.fromJson(data) as T;
    }
    if (t == _ii36jw3w.WardenPanel) {
      return _ii36jw3w.WardenPanel.fromJson(data) as T;
    }
    if (t == _is.getType<_iirho818.AccessCard?>()) {
      return (data != null ? _iirho818.AccessCard.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_igjgia3g.AccessPoint?>()) {
      return (data != null ? _igjgia3g.AccessPoint.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_inzhj6mh.AccountRow?>()) {
      return (data != null ? _inzhj6mh.AccountRow.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ihg6j5xs.AnnouncementClue?>()) {
      return (data != null ? _ihg6j5xs.AnnouncementClue.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_im4thxnc.BadgeClue?>()) {
      return (data != null ? _im4thxnc.BadgeClue.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iikff0c4.BadgeSighting?>()) {
      return (data != null ? _iikff0c4.BadgeSighting.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_ic0a6nkv.ChatMessage?>()) {
      return (data != null ? _ic0a6nkv.ChatMessage.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ionmvqkc.ComputerClue?>()) {
      return (data != null ? _ionmvqkc.ComputerClue.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_isg6xis8.DriveClue?>()) {
      return (data != null ? _isg6xis8.DriveClue.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ivvsatdm.DutyRow?>()) {
      return (data != null ? _ivvsatdm.DutyRow.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i5m5m0b3.EmailClue?>()) {
      return (data != null ? _i5m5m0b3.EmailClue.fromJson(data) : null) as T;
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
    if (t == _is.getType<_i8vri3cs.IncidentResult?>()) {
      return (data != null ? _i8vri3cs.IncidentResult.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iu31mge8.InputType?>()) {
      return (data != null ? _iu31mge8.InputType.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_id4tygpj.MissionStep?>()) {
      return (data != null ? _id4tygpj.MissionStep.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ip1fv37o.NetworkClue?>()) {
      return (data != null ? _ip1fv37o.NetworkClue.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i64d2hor.Notice?>()) {
      return (data != null ? _i64d2hor.Notice.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i2lawo63.PlayerInput?>()) {
      return (data != null ? _i2lawo63.PlayerInput.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_izprdf8z.PlayerRole?>()) {
      return (data != null ? _izprdf8z.PlayerRole.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ivymw80h.RouteTime?>()) {
      return (data != null ? _ivymw80h.RouteTime.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iu3rntme.ScorePart?>()) {
      return (data != null ? _iu3rntme.ScorePart.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_im9dtru2.SeatTicket?>()) {
      return (data != null ? _im9dtru2.SeatTicket.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_iiopg6sw.StaffContact?>()) {
      return (data != null ? _iiopg6sw.StaffContact.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ileok0r1.TrafficRow?>()) {
      return (data != null ? _ileok0r1.TrafficRow.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_ii36jw3w.WardenPanel?>()) {
      return (data != null ? _ii36jw3w.WardenPanel.fromJson(data) : null) as T;
    }
    if (t == List<String>) {
      return (data as List).map((e) => deserialize<String>(e)).toList() as T;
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
    if (t == List<_ivymw80h.RouteTime>) {
      return (data as List)
              .map((e) => deserialize<_ivymw80h.RouteTime>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_ivymw80h.RouteTime>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_ivymw80h.RouteTime>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<_isg6xis8.DriveClue>) {
      return (data as List)
              .map((e) => deserialize<_isg6xis8.DriveClue>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_isg6xis8.DriveClue>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_isg6xis8.DriveClue>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<_ivvsatdm.DutyRow>) {
      return (data as List)
              .map((e) => deserialize<_ivvsatdm.DutyRow>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_ivvsatdm.DutyRow>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_ivvsatdm.DutyRow>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<_ihg6j5xs.AnnouncementClue>) {
      return (data as List)
              .map((e) => deserialize<_ihg6j5xs.AnnouncementClue>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_ihg6j5xs.AnnouncementClue>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_ihg6j5xs.AnnouncementClue>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<_ip1fv37o.NetworkClue>) {
      return (data as List)
              .map((e) => deserialize<_ip1fv37o.NetworkClue>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_ip1fv37o.NetworkClue>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_ip1fv37o.NetworkClue>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == _is.getType<List<String>?>()) {
      return (data != null
              ? (data as List).map((e) => deserialize<String>(e)).toList()
              : null)
          as T;
    }
    if (t == List<_iu3rntme.ScorePart>) {
      return (data as List)
              .map((e) => deserialize<_iu3rntme.ScorePart>(e))
              .toList()
          as T;
    }
    if (t == List<_i8vri3cs.IncidentResult>) {
      return (data as List)
              .map((e) => deserialize<_i8vri3cs.IncidentResult>(e))
              .toList()
          as T;
    }
    if (t == Map<String, double>) {
      return (data as Map).map(
            (k, v) => MapEntry(deserialize<String>(k), deserialize<double>(v)),
          )
          as T;
    }
    if (t == List<_ic0a6nkv.ChatMessage>) {
      return (data as List)
              .map((e) => deserialize<_ic0a6nkv.ChatMessage>(e))
              .toList()
          as T;
    }
    if (t == List<_iirho818.AccessCard>) {
      return (data as List)
              .map((e) => deserialize<_iirho818.AccessCard>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_iirho818.AccessCard>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_iirho818.AccessCard>(e))
                    .toList()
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
    if (t == List<_iikff0c4.BadgeSighting>) {
      return (data as List)
              .map((e) => deserialize<_iikff0c4.BadgeSighting>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_iikff0c4.BadgeSighting>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_iikff0c4.BadgeSighting>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<_inzhj6mh.AccountRow>) {
      return (data as List)
              .map((e) => deserialize<_inzhj6mh.AccountRow>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_inzhj6mh.AccountRow>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_inzhj6mh.AccountRow>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<_iiopg6sw.StaffContact>) {
      return (data as List)
              .map((e) => deserialize<_iiopg6sw.StaffContact>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_iiopg6sw.StaffContact>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_iiopg6sw.StaffContact>(e))
                    .toList()
              : null)
          as T;
    }
    if (t == List<_igjgia3g.AccessPoint>) {
      return (data as List)
              .map((e) => deserialize<_igjgia3g.AccessPoint>(e))
              .toList()
          as T;
    }
    if (t == _is.getType<List<_igjgia3g.AccessPoint>?>()) {
      return (data != null
              ? (data as List)
                    .map((e) => deserialize<_igjgia3g.AccessPoint>(e))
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
      _iirho818.AccessCard => 'AccessCard',
      _igjgia3g.AccessPoint => 'AccessPoint',
      _inzhj6mh.AccountRow => 'AccountRow',
      _ihg6j5xs.AnnouncementClue => 'AnnouncementClue',
      _im4thxnc.BadgeClue => 'BadgeClue',
      _iikff0c4.BadgeSighting => 'BadgeSighting',
      _ic0a6nkv.ChatMessage => 'ChatMessage',
      _ionmvqkc.ComputerClue => 'ComputerClue',
      _isg6xis8.DriveClue => 'DriveClue',
      _ivvsatdm.DutyRow => 'DutyRow',
      _i5m5m0b3.EmailClue => 'EmailClue',
      _ieqdog8n.EvacueePanel => 'EvacueePanel',
      _ilqtzmkd.GameException => 'GameException',
      _iqvgpn22.GamePhase => 'GamePhase',
      _i7v21pis.GameResult => 'GameResult',
      _itf7rpw0.GameView => 'GameView',
      _i8vri3cs.IncidentResult => 'IncidentResult',
      _iu31mge8.InputType => 'InputType',
      _id4tygpj.MissionStep => 'MissionStep',
      _ip1fv37o.NetworkClue => 'NetworkClue',
      _i64d2hor.Notice => 'Notice',
      _i2lawo63.PlayerInput => 'PlayerInput',
      _izprdf8z.PlayerRole => 'PlayerRole',
      _ivymw80h.RouteTime => 'RouteTime',
      _iu3rntme.ScorePart => 'ScorePart',
      _im9dtru2.SeatTicket => 'SeatTicket',
      _iiopg6sw.StaffContact => 'StaffContact',
      _ileok0r1.TrafficRow => 'TrafficRow',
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
      case _iirho818.AccessCard():
        return 'AccessCard';
      case _igjgia3g.AccessPoint():
        return 'AccessPoint';
      case _inzhj6mh.AccountRow():
        return 'AccountRow';
      case _ihg6j5xs.AnnouncementClue():
        return 'AnnouncementClue';
      case _im4thxnc.BadgeClue():
        return 'BadgeClue';
      case _iikff0c4.BadgeSighting():
        return 'BadgeSighting';
      case _ic0a6nkv.ChatMessage():
        return 'ChatMessage';
      case _ionmvqkc.ComputerClue():
        return 'ComputerClue';
      case _isg6xis8.DriveClue():
        return 'DriveClue';
      case _ivvsatdm.DutyRow():
        return 'DutyRow';
      case _i5m5m0b3.EmailClue():
        return 'EmailClue';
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
      case _i8vri3cs.IncidentResult():
        return 'IncidentResult';
      case _iu31mge8.InputType():
        return 'InputType';
      case _id4tygpj.MissionStep():
        return 'MissionStep';
      case _ip1fv37o.NetworkClue():
        return 'NetworkClue';
      case _i64d2hor.Notice():
        return 'Notice';
      case _i2lawo63.PlayerInput():
        return 'PlayerInput';
      case _izprdf8z.PlayerRole():
        return 'PlayerRole';
      case _ivymw80h.RouteTime():
        return 'RouteTime';
      case _iu3rntme.ScorePart():
        return 'ScorePart';
      case _im9dtru2.SeatTicket():
        return 'SeatTicket';
      case _iiopg6sw.StaffContact():
        return 'StaffContact';
      case _ileok0r1.TrafficRow():
        return 'TrafficRow';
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
    if (dataClassName == 'AccessCard') {
      return deserialize<_iirho818.AccessCard>(data['data']);
    }
    if (dataClassName == 'AccessPoint') {
      return deserialize<_igjgia3g.AccessPoint>(data['data']);
    }
    if (dataClassName == 'AccountRow') {
      return deserialize<_inzhj6mh.AccountRow>(data['data']);
    }
    if (dataClassName == 'AnnouncementClue') {
      return deserialize<_ihg6j5xs.AnnouncementClue>(data['data']);
    }
    if (dataClassName == 'BadgeClue') {
      return deserialize<_im4thxnc.BadgeClue>(data['data']);
    }
    if (dataClassName == 'BadgeSighting') {
      return deserialize<_iikff0c4.BadgeSighting>(data['data']);
    }
    if (dataClassName == 'ChatMessage') {
      return deserialize<_ic0a6nkv.ChatMessage>(data['data']);
    }
    if (dataClassName == 'ComputerClue') {
      return deserialize<_ionmvqkc.ComputerClue>(data['data']);
    }
    if (dataClassName == 'DriveClue') {
      return deserialize<_isg6xis8.DriveClue>(data['data']);
    }
    if (dataClassName == 'DutyRow') {
      return deserialize<_ivvsatdm.DutyRow>(data['data']);
    }
    if (dataClassName == 'EmailClue') {
      return deserialize<_i5m5m0b3.EmailClue>(data['data']);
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
    if (dataClassName == 'IncidentResult') {
      return deserialize<_i8vri3cs.IncidentResult>(data['data']);
    }
    if (dataClassName == 'InputType') {
      return deserialize<_iu31mge8.InputType>(data['data']);
    }
    if (dataClassName == 'MissionStep') {
      return deserialize<_id4tygpj.MissionStep>(data['data']);
    }
    if (dataClassName == 'NetworkClue') {
      return deserialize<_ip1fv37o.NetworkClue>(data['data']);
    }
    if (dataClassName == 'Notice') {
      return deserialize<_i64d2hor.Notice>(data['data']);
    }
    if (dataClassName == 'PlayerInput') {
      return deserialize<_i2lawo63.PlayerInput>(data['data']);
    }
    if (dataClassName == 'PlayerRole') {
      return deserialize<_izprdf8z.PlayerRole>(data['data']);
    }
    if (dataClassName == 'RouteTime') {
      return deserialize<_ivymw80h.RouteTime>(data['data']);
    }
    if (dataClassName == 'ScorePart') {
      return deserialize<_iu3rntme.ScorePart>(data['data']);
    }
    if (dataClassName == 'SeatTicket') {
      return deserialize<_im9dtru2.SeatTicket>(data['data']);
    }
    if (dataClassName == 'StaffContact') {
      return deserialize<_iiopg6sw.StaffContact>(data['data']);
    }
    if (dataClassName == 'TrafficRow') {
      return deserialize<_ileok0r1.TrafficRow>(data['data']);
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
