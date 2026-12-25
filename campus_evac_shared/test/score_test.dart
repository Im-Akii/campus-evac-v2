import 'package:campus_evac_shared/campus_evac_shared.dart';
import 'package:test/test.dart';

void main() {
  Score play({
    bool escaped = true,
    int incidents = 3,
    List<int> wrong = const [0, 0, 0],
    double left = 210,
    double air = 100,
  }) => Score.of(
    escaped: escaped,
    incidents: incidents,
    wrongByRoom: wrong,
    secondsLeft: left,
    secondsAllowed: 420,
    air: air,
  );

  test('a perfect game is worth exactly 1000', () {
    expect(play().total, 1000);
    expect(play().grade, 'S');
    // Being faster still cannot pass the top.
    expect(play(left: 419).total, 1000);
  });

  test('a wrong choice costs more than a slower game', () {
    final careful = play(left: 210 - 60);
    final hasty = play(wrong: [1, 0, 0]);
    expect(careful.total, greaterThan(hasty.total));
    expect(play(wrong: [9, 0, 0]).accuracy, 200);
  });

  test('a team that does not get out keeps the rooms it secured', () {
    final score = play(escaped: false, wrong: [0, 1], left: 100);
    expect(score.escape + score.speed + score.air, 0);
    expect(score.total, 200 + 160);
    expect(play(escaped: false, wrong: []).total, 0);
    expect(play(escaped: false, wrong: []).grade, 'D');
  });

  test('is the same every time and never leaves 0 to 1000', () {
    for (final escaped in [true, false]) {
      for (final air in [0.0, 55.5, 100.0]) {
        for (final left in [0.0, 1.0, 420.0]) {
          final score = play(escaped: escaped, left: left, air: air);
          expect(score.total, inInclusiveRange(0, 1000));
          expect(
            play(escaped: escaped, left: left, air: air).total,
            score.total,
          );
        }
      }
    }
  });

  test('is worth the same on a level with more incidents', () {
    for (final many in [5, 6, 7]) {
      final perfect = play(incidents: many, wrong: List.filled(many, 0));
      expect(perfect.total, 1000);
      final half = play(
        escaped: false,
        incidents: many,
        wrong: List.filled(many ~/ 2, 0),
      );
      expect(half.rooms, inInclusiveRange(100, 150));
    }
  });

  test('each level is harder than the one before, with more to do', () {
    for (var i = 1; i < Level.values.length; i++) {
      final easier = Level.values[i - 1];
      final harder = Level.values[i];
      expect(harder.seconds, greaterThan(easier.seconds));
      expect(harder.smokeSpeed, greaterThanOrEqualTo(easier.smokeSpeed));
      expect(harder.wrongChoiceSmoke, greaterThan(easier.wrongChoiceSmoke));
      expect(harder.extraDecoys, greaterThan(easier.extraDecoys));
      expect(harder.autoHintSeconds, isNull);
    }
    for (final level in Level.values.skip(1)) {
      expect(level.openRooms, containsAll(Level.lockdown.openRooms));
      expect(level.incidents, greaterThan(Level.lockdown.incidents));
    }
    expect(Level.lockdown.autoHintSeconds, isNotNull);
    expect(Level.playable, contains(Level.lockdown));
  });
}
