import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac/client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a call to a server that is waking up is made again', () async {
    var calls = 0;
    final answer = await patiently(() async {
      if (++calls == 1) throw Exception('no answer');
      return 'a room';
    });
    expect(answer, 'a room');
  });

  test('it gives up after the second try', () async {
    var calls = 0;
    await expectLater(
      patiently(() async {
        calls++;
        throw Exception('no answer');
      }),
      throwsException,
    );
    expect(calls, 2);
  });

  test('an answer that says no is final', () async {
    var calls = 0;
    await expectLater(
      patiently(() async {
        calls++;
        throw GameException(message: 'No room has that code.');
      }),
      throwsA(isA<GameException>()),
    );
    expect(calls, 1);
  });
}
