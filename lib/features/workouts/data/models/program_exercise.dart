import 'exercise.dart';

/// `program_exercises` satırı + bağlı egzersiz.
class ProgramExercise {
  const ProgramExercise({
    this.id,
    required this.exercise,
    required this.sets,
    required this.repsMin,
    required this.repsMax,
    required this.restSec,
    this.orderIndex = 0,
  });

  final String? id;
  final Exercise exercise;
  final int sets;
  final int repsMin;
  final int repsMax;
  final int restSec;
  final int orderIndex;

  /// "8-12" ya da "10"
  String get repsLabel => repsMin == repsMax ? '$repsMin' : '$repsMin-$repsMax';

  /// "3 set × 8-12 tekrar"
  String get setsRepsLabel => '$sets set × $repsLabel tekrar';

  factory ProgramExercise.fromJson(Map<String, dynamic> json) =>
      ProgramExercise(
        id: json['id'] as String?,
        exercise: Exercise.fromJson(json['exercises'] as Map<String, dynamic>),
        sets: (json['sets'] as num).toInt(),
        repsMin: (json['reps_min'] as num).toInt(),
        repsMax: (json['reps_max'] as num).toInt(),
        restSec: (json['rest_sec'] as num).toInt(),
        orderIndex: (json['order_index'] as num?)?.toInt() ?? 0,
      );

  /// `save_user_program` RPC'sinin beklediği biçim.
  Map<String, dynamic> toRpcJson() => {
    'exercise_id': exercise.id,
    'sets': sets,
    'reps_min': repsMin,
    'reps_max': repsMax,
    'rest_sec': restSec,
  };

  ProgramExercise copyWith({
    int? sets,
    int? repsMin,
    int? repsMax,
    int? restSec,
  }) {
    return ProgramExercise(
      id: id,
      exercise: exercise,
      sets: sets ?? this.sets,
      repsMin: repsMin ?? this.repsMin,
      repsMax: repsMax ?? this.repsMax,
      restSec: restSec ?? this.restSec,
      orderIndex: orderIndex,
    );
  }
}
