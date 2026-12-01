/// `workout_logs` tablosu satırı.
class WorkoutLog {
  const WorkoutLog({
    this.id,
    required this.userId,
    this.programId,
    this.programName,
    required this.startedAt,
    this.finishedAt,
    this.durationMin,
    this.caloriesBurned,
  });

  final String? id;
  final String userId;
  final String? programId;

  /// `programs(name)` ile birlikte çekildiyse dolu.
  final String? programName;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final int? durationMin;
  final int? caloriesBurned;

  bool get isFinished => finishedAt != null;

  factory WorkoutLog.fromJson(Map<String, dynamic> json) {
    final finished = json['finished_at'] as String?;
    final program = json['programs'];
    return WorkoutLog(
      id: json['id'] as String?,
      userId: json['user_id'] as String,
      programId: json['program_id'] as String?,
      programName: program is Map ? program['name'] as String? : null,
      startedAt: DateTime.parse(json['started_at'] as String).toLocal(),
      finishedAt: finished == null ? null : DateTime.parse(finished).toLocal(),
      durationMin: (json['duration_min'] as num?)?.toInt(),
      caloriesBurned: (json['calories_burned'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'user_id': userId,
    'program_id': programId,
    'started_at': startedAt.toUtc().toIso8601String(),
    'finished_at': finishedAt?.toUtc().toIso8601String(),
    'duration_min': durationMin,
    'calories_burned': caloriesBurned,
  };
}
