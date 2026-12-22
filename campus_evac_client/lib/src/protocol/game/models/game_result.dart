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
import 'package:serverpod_client/serverpod_client.dart' as _isc;

abstract class GameResult
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  GameResult._({
    required this.escaped,
    required this.headline,
    required this.secondsUsed,
    required this.puzzlesSolved,
    required this.wrongAnswers,
    required this.score,
    required this.grade,
  });

  factory GameResult({
    required bool escaped,
    required String headline,
    required int secondsUsed,
    required int puzzlesSolved,
    required int wrongAnswers,
    required int score,
    required String grade,
  }) = _GameResultImpl;

  factory GameResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return GameResult(
      escaped: _isc.BoolJsonExtension.fromJson(jsonSerialization['escaped']),
      headline: jsonSerialization['headline'] as String,
      secondsUsed: jsonSerialization['secondsUsed'] as int,
      puzzlesSolved: jsonSerialization['puzzlesSolved'] as int,
      wrongAnswers: jsonSerialization['wrongAnswers'] as int,
      score: jsonSerialization['score'] as int,
      grade: jsonSerialization['grade'] as String,
    );
  }

  bool escaped;

  String headline;

  int secondsUsed;

  int puzzlesSolved;

  int wrongAnswers;

  int score;

  String grade;

  /// Returns a shallow copy of this [GameResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  GameResult copyWith({
    bool? escaped,
    String? headline,
    int? secondsUsed,
    int? puzzlesSolved,
    int? wrongAnswers,
    int? score,
    String? grade,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'GameResult',
      'escaped': escaped,
      'headline': headline,
      'secondsUsed': secondsUsed,
      'puzzlesSolved': puzzlesSolved,
      'wrongAnswers': wrongAnswers,
      'score': score,
      'grade': grade,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'GameResult',
      'escaped': escaped,
      'headline': headline,
      'secondsUsed': secondsUsed,
      'puzzlesSolved': puzzlesSolved,
      'wrongAnswers': wrongAnswers,
      'score': score,
      'grade': grade,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _GameResultImpl extends GameResult {
  _GameResultImpl({
    required bool escaped,
    required String headline,
    required int secondsUsed,
    required int puzzlesSolved,
    required int wrongAnswers,
    required int score,
    required String grade,
  }) : super._(
         escaped: escaped,
         headline: headline,
         secondsUsed: secondsUsed,
         puzzlesSolved: puzzlesSolved,
         wrongAnswers: wrongAnswers,
         score: score,
         grade: grade,
       );

  /// Returns a shallow copy of this [GameResult]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  GameResult copyWith({
    bool? escaped,
    String? headline,
    int? secondsUsed,
    int? puzzlesSolved,
    int? wrongAnswers,
    int? score,
    String? grade,
  }) {
    return GameResult(
      escaped: escaped ?? this.escaped,
      headline: headline ?? this.headline,
      secondsUsed: secondsUsed ?? this.secondsUsed,
      puzzlesSolved: puzzlesSolved ?? this.puzzlesSolved,
      wrongAnswers: wrongAnswers ?? this.wrongAnswers,
      score: score ?? this.score,
      grade: grade ?? this.grade,
    );
  }
}
