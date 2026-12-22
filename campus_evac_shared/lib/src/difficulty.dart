/// How hard one game is. Only numbers change between levels, never the rules.
enum Difficulty {
  recruit(
    'Recruit',
    seconds: 420,
    smokeSpeed: 0.75,
    wrongChoiceSmoke: 20,
    extraDecoys: 0,
    autoHintSeconds: 25,
  ),

  /// Shown as Operator, which is a reserved word in Dart.
  standard(
    'Operator',
    seconds: 420,
    smokeSpeed: 1,
    wrongChoiceSmoke: 30,
    extraDecoys: 1,
  ),
  specialist(
    'Specialist',
    seconds: 300,
    smokeSpeed: 1.5,
    wrongChoiceSmoke: 35,
    extraDecoys: 2,
    hintLimit: 2,
  );

  const Difficulty(
    this.label, {
    required this.seconds,
    required this.smokeSpeed,
    required this.wrongChoiceSmoke,
    required this.extraDecoys,
    this.autoHintSeconds,
    this.hintLimit,
  });

  final String label;

  /// Time on the clock, which starts when the tutorial door opens.
  final double seconds;

  /// How fast the smoke's own clock runs next to the real one.
  final double smokeSpeed;

  /// Seconds a wrong choice adds to the smoke's clock.
  final double wrongChoiceSmoke;

  /// Harmless items added to each incident.
  final int extraDecoys;

  /// Seconds without progress before a hint appears by itself. Null means the
  /// players have to ask.
  final double? autoHintSeconds;

  /// How many hints a team may ask for in one game. Null means no limit.
  final int? hintLimit;
}
