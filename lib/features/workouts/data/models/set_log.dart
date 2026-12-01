/// `set_logs` tablosu satırı (antrenmanda tamamlanan bir set).
class SetLog {
  const SetLog({
    this.id,
    required this.workoutLogId,
    required this.exerciseId,
    required this.setNumber,
    this.reps,
    this.weightKg,
    this.completed = true,
    this.createdAt,
  });

  final String? id;
  final String workoutLogId;
  final String exerciseId;
  final int setNumber;
  final int? reps;
  final double? weightKg;
  final bool completed;
  final DateTime? createdAt;

  /// Hacim = ağırlık × tekrar (ağırlıksız setlerde 0).
  double get volume => (weightKg ?? 0) * (reps ?? 0);

  factory SetLog.fromJson(Map<String, dynamic> json) {
    final created = json['created_at'] as String?;
    return SetLog(
      id: json['id'] as String?,
      workoutLogId: json['workout_log_id'] as String,
      exerciseId: json['exercise_id'] as String,
      setNumber: (json['set_number'] as num).toInt(),
      reps: (json['reps'] as num?)?.toInt(),
      weightKg: (json['weight_kg'] as num?)?.toDouble(),
      completed: json['completed'] as bool? ?? false,
      createdAt: created == null ? null : DateTime.parse(created).toLocal(),
    );
  }

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'workout_log_id': workoutLogId,
    'exercise_id': exerciseId,
    'set_number': setNumber,
    'reps': reps,
    'weight_kg': weightKg,
    'completed': completed,
  };
}
