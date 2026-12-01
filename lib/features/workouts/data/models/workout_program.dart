import '../../../../core/models/fitness_enums.dart';
import 'program_exercise.dart';

/// `programs` tablosu satırı (+ liste kartı için hareket sayısı ve
/// ilk hareketin görseli).
class WorkoutProgram {
  const WorkoutProgram({
    required this.id,
    this.userId,
    required this.name,
    required this.category,
    this.targetMuscles,
    this.durationMin,
    this.imageUrl,
    this.isTemplate = false,
    this.exerciseCount = 0,
    this.previewImageUrl,
    this.previewMuscleGroup,
  });

  final String id;
  final String? userId;
  final String name;
  final FitnessGoal category;
  final String? targetMuscles;
  final int? durationMin;
  final String? imageUrl;
  final bool isTemplate;
  final int exerciseCount;

  /// İlk hareketin görseli (program görseli yoksa kartta bu gösterilir).
  final String? previewImageUrl;
  final String? previewMuscleGroup;

  /// Kartta gösterilecek görsel: önce programın kendi görseli.
  String? get displayImageUrl =>
      (imageUrl?.isNotEmpty ?? false) ? imageUrl : previewImageUrl;

  /// "6 hareket • 50 dk"
  String get summaryLabel => [
    '$exerciseCount hareket',
    if (durationMin != null) '$durationMin dk',
  ].join(' • ');

  /// `program_exercises` iki biçimde gelebilir:
  /// - `program_exercises(count)` -> [{"count": 6}]
  /// - `program_exercises(order_index, exercises(image_url, muscle_group))`
  factory WorkoutProgram.fromJson(Map<String, dynamic> json) {
    final raw = json['program_exercises'];
    var count = 0;
    String? previewImage;
    String? previewMuscle;
    if (raw is List && raw.isNotEmpty) {
      final first = raw.first as Map<String, dynamic>;
      if (first.containsKey('count')) {
        count = (first['count'] as num?)?.toInt() ?? 0;
      } else {
        count = raw.length;
        final sorted = [...raw.cast<Map<String, dynamic>>()]
          ..sort(
            (a, b) => ((a['order_index'] as num?) ?? 0).compareTo(
              (b['order_index'] as num?) ?? 0,
            ),
          );
        final ex = sorted.first['exercises'] as Map<String, dynamic>?;
        previewImage = ex?['image_url'] as String?;
        previewMuscle = ex?['muscle_group'] as String?;
      }
    }
    return WorkoutProgram(
      id: json['id'] as String,
      userId: json['user_id'] as String?,
      name: json['name'] as String,
      category:
          FitnessGoal.fromDb(json['category'] as String?) ??
          FitnessGoal.general,
      targetMuscles: json['target_muscles'] as String?,
      durationMin: (json['duration_min'] as num?)?.toInt(),
      imageUrl: json['image_url'] as String?,
      isTemplate: json['is_template'] as bool? ?? false,
      exerciseCount: count,
      previewImageUrl: previewImage,
      previewMuscleGroup: previewMuscle,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'name': name,
    'category': category.dbValue,
    'target_muscles': targetMuscles,
    'duration_min': durationMin,
    'image_url': imageUrl,
    'is_template': isTemplate,
  };
}

/// Program + sıralı hareketleri (detay, oturum ve düzenleyici için).
class ProgramDetail {
  const ProgramDetail({required this.program, required this.exercises});

  final WorkoutProgram program;
  final List<ProgramExercise> exercises;

  factory ProgramDetail.fromJson(Map<String, dynamic> json) {
    final list =
        ((json['program_exercises'] as List?) ?? const [])
            .cast<Map<String, dynamic>>()
            .map(ProgramExercise.fromJson)
            .toList()
          ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    final base = WorkoutProgram.fromJson({...json, 'program_exercises': null});
    final first = list.isEmpty ? null : list.first.exercise;
    return ProgramDetail(
      program: WorkoutProgram(
        id: base.id,
        userId: base.userId,
        name: base.name,
        category: base.category,
        targetMuscles: base.targetMuscles,
        durationMin: base.durationMin,
        imageUrl: base.imageUrl,
        isTemplate: base.isTemplate,
        exerciseCount: list.length,
        previewImageUrl: first?.imageUrl,
        previewMuscleGroup: first?.muscleGroup,
      ),
      exercises: list,
    );
  }
}
