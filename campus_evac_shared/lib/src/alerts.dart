import 'layout.dart';

/// What the hacker is doing in a place, in one line. Both players read it, so
/// it never holds a clue. Every place is one step of the same attack: somebody
/// clicked a link in an email, and from there the hacker went on.
String? alertIn(RoomId room) => switch (room) {
  RoomId.library => 'One of these emails is a trap',
  RoomId.lab => 'A computer is sending our files out',
  RoomId.cafeteria => 'Somebody is using a stolen password',
  RoomId.serverRoom => 'Ransomware has locked our files',
  RoomId.staffRoom => 'The hacker gave an account more rights',
  RoomId.broadcast => 'Scam callers pretend to be our staff',
  RoomId.gym => 'A fake Wi-Fi is stealing passwords',
  RoomId.gate => 'Whose account did the hacker use?',
  _ => null,
};
