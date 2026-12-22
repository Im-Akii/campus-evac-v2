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
import 'package:campus_evac_server/src/generated/game/models/player_input.dart'
    as _i45wge07;
import 'package:campus_evac_server/src/generated/game/models/player_role.dart'
    as _i8h7g7l9;
import 'package:serverpod/serverpod.dart' as _is;
import '../game/game_endpoint.dart' as _im5t12sm;

class Endpoints extends _is.EndpointDispatch {
  @override
  void initializeEndpoints(_is.Server server) {
    initializeOwnEndpoints(server);
  }

  @override
  void initializeOwnEndpoints(_is.Server server) {
    var endpoints = <String, _is.Endpoint>{
      'game': _im5t12sm.GameEndpoint()
        ..initialize(
          server,
          'game',
          null,
        ),
    };
    connectors['game'] = _is.EndpointConnector(
      name: 'game',
      endpoint: endpoints['game']!,
      methodConnectors: {
        'createRoom': _is.MethodConnector(
          name: 'createRoom',
          params: {
            'role': _is.ParameterDescription(
              name: 'role',
              type: _is.getType<_i8h7g7l9.PlayerRole>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async =>
                  (endpoints['game'] as _im5t12sm.GameEndpoint).createRoom(
                    session,
                    params['role'],
                  ),
        ),
        'joinRoom': _is.MethodConnector(
          name: 'joinRoom',
          params: {
            'code': _is.ParameterDescription(
              name: 'code',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
              ) async => (endpoints['game'] as _im5t12sm.GameEndpoint).joinRoom(
                session,
                params['code'],
              ),
        ),
        'play': _is.MethodStreamConnector(
          name: 'play',
          params: {
            'token': _is.ParameterDescription(
              name: 'token',
              type: _is.getType<String>(),
              nullable: false,
            ),
          },
          streamParams: {
            'inputs': _is.StreamParameterDescription<_i45wge07.PlayerInput>(
              name: 'inputs',
              nullable: false,
            ),
          },
          returnType: _is.MethodStreamReturnType.streamType,
          call:
              (
                _is.Session session,
                Map<String, dynamic> params,
                Map<String, Stream> streamParams,
              ) => (endpoints['game'] as _im5t12sm.GameEndpoint).play(
                session,
                params['token'],
                streamParams['inputs']!.cast<_i45wge07.PlayerInput>(),
              ),
        ),
      },
    );
  }
}
