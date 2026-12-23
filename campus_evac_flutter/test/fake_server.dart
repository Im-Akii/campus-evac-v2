import 'dart:async';

import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:flutter_test/flutter_test.dart';

/// A server that speaks only when the test says so.
class FakeServer extends Fake implements Client, EndpointGame {
  final views = StreamController<GameView>();
  final heard = <PlayerInput>[];
  bool closed = false;

  @override
  EndpointGame get game => this;

  @override
  Stream<GameView> play(String token, Stream<PlayerInput> inputs) {
    inputs.listen(heard.add);
    return views.stream;
  }

  @override
  void close() => closed = true;
}
