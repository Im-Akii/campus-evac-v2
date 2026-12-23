import 'package:campus_evac/game/invite.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a link leads to its room, whatever else was in the address', () {
    final link = inviteLink(
      Uri.parse('https://campus-evac.serverpod.space/?room=OLDX#/'),
      'ABCD',
    );
    expect(link, 'https://campus-evac.serverpod.space/?room=ABCD');
    expect(invitedTo(Uri.parse(link)), 'ABCD');
    expect(
      inviteLink(Uri.parse('http://localhost:8082/'), 'ABCD'),
      'http://localhost:8082/?room=ABCD',
    );
  });

  test('anything that is not a room code is ignored', () {
    for (final address in [
      '',
      '?room=',
      '?room=ABC',
      '?room=<b>x',
      '?a=ABCD',
    ]) {
      expect(invitedTo(Uri.parse('https://x.test/$address')), isNull);
    }
    expect(invitedTo(Uri.parse('https://x.test/?room=abcd')), 'ABCD');
  });
}
