import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:serverpod_flutter/serverpod_flutter.dart';

/// Talks to the game server. This one is for calls that get a single answer,
/// such as opening a room.
///
/// The address comes from `--dart-define=SERVER_URL=...`, from the server that
/// also serves the web app, or from assets/config.json.
late final Client client;

Future<void> initializeClient() async => client = Client(await getServerUrl());

/// A client with a connection of its own, for a seat in a game.
Client newClient() => Client(client.host);
