import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:test/test.dart';

void main() {
  test('starts clear and only grows', () {
    for (final room in RoomId.values) {
      var last = 0.0;
      expect(smokeIn(room, 0), 0);
      for (var t = 0.0; t < 600; t += 5) {
        final now = smokeIn(room, t);
        expect(now, inInclusiveRange(last, 1));
        last = now;
      }
    }
  });

  test('every indoor room fills in the end and the yard never does', () {
    for (final room in RoomId.values) {
      expect(smokeIn(room, 600) > breathableSmoke, room != RoomId.yard);
    }
  });

  test('follows the team into a room they have secured', () {
    const clock = 90.0;
    expect(smokeIn(RoomId.library, clock), 0);
    expect(smokeIn(RoomId.library, clock, securedAt: 20), greaterThan(0.5));
    // It never arrives later than it would have by itself.
    expect(
      smokeIn(RoomId.library, 150, securedAt: 149),
      smokeIn(RoomId.library, 150),
    );
  });

  test('air drains in smoke, recovers in clean air, and is bounded', () {
    expect(airAfter(50, 0.9, 1), lessThan(50));
    expect(airAfter(50, breathableSmoke, 1), greaterThan(50));
    expect(airAfter(1, 1, 60), 0);
    expect(airAfter(99, 0, 60), fullAir);
  });
}
