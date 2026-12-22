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
import 'dart:async' as _ida;
import 'package:campus_evac_client/src/protocol/game/models/game_view.dart'
    as _izocf7ht;
import 'package:campus_evac_client/src/protocol/game/models/player_input.dart'
    as _igv85dce;
import 'package:campus_evac_client/src/protocol/game/models/player_role.dart'
    as _i79ssapt;
import 'package:campus_evac_client/src/protocol/game/models/seat_ticket.dart'
    as _iy288e9l;
import 'package:http/http.dart' as _i85jenna;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'protocol.dart' as _il2as5qe;

/// Everything the app can ask the server to do.
/// {@category Endpoint}
class EndpointGame extends _isc.EndpointRef {
  EndpointGame(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'game';

  /// Opens a room and takes a seat in it.
  _ida.Future<_iy288e9l.SeatTicket> createRoom(_i79ssapt.PlayerRole role) =>
      caller.callServerEndpoint<_iy288e9l.SeatTicket>(
        'game',
        'createRoom',
        {'role': role},
      );

  /// Takes the free seat in a room.
  _ida.Future<_iy288e9l.SeatTicket> joinRoom(String code) =>
      caller.callServerEndpoint<_iy288e9l.SeatTicket>(
        'game',
        'joinRoom',
        {'code': code},
      );

  /// The live connection for one seat: actions go in, that player's own view
  /// of the game comes out. Holding it open is what keeps the seat connected.
  _ida.Stream<_izocf7ht.GameView> play(
    String token,
    _ida.Stream<_igv85dce.PlayerInput> inputs,
  ) =>
      caller.callStreamingServerEndpoint<
        _ida.Stream<_izocf7ht.GameView>,
        _izocf7ht.GameView
      >(
        'game',
        'play',
        {'token': token},
        {'inputs': inputs},
      );
}

class Client extends _isc.ServerpodClientShared {
  Client(
    String host, {
    dynamic securityContext,
    Duration? streamingConnectionTimeout,
    Duration? connectionTimeout,
    Function(
      _isc.MethodCallContext,
      Object,
      StackTrace,
    )?
    onFailedCall,
    Function(_isc.MethodCallContext)? onSucceededCall,
    bool? disconnectStreamsOnLostInternetConnection,
    _i85jenna.Client? httpClientOverride,
  }) : super(
         host,
         _il2as5qe.Protocol(),
         securityContext: securityContext,
         streamingConnectionTimeout: streamingConnectionTimeout,
         connectionTimeout: connectionTimeout,
         onFailedCall: onFailedCall,
         onSucceededCall: onSucceededCall,
         disconnectStreamsOnLostInternetConnection:
             disconnectStreamsOnLostInternetConnection,
         httpClientOverride: httpClientOverride,
       );

  late final EndpointGame game = EndpointGame(this);

  @override
  Map<String, _isc.EndpointRef> get endpointRefLookup => {'game': game};

  @override
  Map<String, _isc.ModuleEndpointCaller> get moduleLookup => {};
}
