import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';

/// The game state in the terms of the shared rules, instead of plain names.
extension ReadView on GameView {
  Set<DoorId> get doors => {
    for (final name in openDoors) DoorId.values.byName(name),
  };

  /// The room the team is working on.
  RoomId get missionRoom => RoomId.values.byName(mission);

  /// The room the evacuee is in.
  RoomId get evacueeRoom => roomAt(evacueeX, evacueeZ) ?? missionRoom;

  Difficulty get level => Difficulty.values.byName(difficulty);

  double smokeAt(RoomId room) => smokeByRoom[room.name] ?? 0;

  bool get isPlaying => phase == GamePhase.playing;
}
