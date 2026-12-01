import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/fitness_enums.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../core/utils/date_ranges.dart';
import 'models/program_exercise.dart';
import 'models/set_log.dart';
import 'models/workout_log.dart';
import 'models/workout_program.dart';

final workoutRepositoryProvider = Provider<WorkoutRepository>(
  (ref) => WorkoutRepository(ref.watch(supabaseClientProvider)),
);

/// Önceki antrenmanda bir hareket için girilen son değerler.
typedef LastSetValues = ({double? weightKg, int? reps});

class WorkoutRepository {
  WorkoutRepository(this._client);

  final SupabaseClient _client;

  /// Hiç antrenman yapılmamışsa önerilen hazır program (seed'deki Full Body).
  static const fullBodyTemplateId = '00000000-0000-4000-a000-000000000004';

  /// Devam eden (bitmemiş) antrenman bu süreden eskiyse yok sayılır.
  static const activeWorkoutMaxAge = Duration(hours: 12);

  static const _programListSelect =
      '*, program_exercises(order_index, exercises(image_url, muscle_group))';
  static const _programDetailSelect = '*, program_exercises(*, exercises(*))';

  // ---------------------------------------------------------------------------
  // Programlar
  // ---------------------------------------------------------------------------

  /// Kullanıcının programları + hazır programlar (RLS ikisini de döndürür).
  /// Sıra: önce kullanıcı programları, sonra hazırlar; her grup kendi içinde
  /// oluşturulma sırasına göre.
  Future<List<WorkoutProgram>> fetchPrograms() async {
    final rows = await _client
        .from('programs')
        .select(_programListSelect)
        .order('is_template', ascending: true)
        .order('created_at', ascending: true)
        .order('id', ascending: true);
    return rows.map(WorkoutProgram.fromJson).toList();
  }

  Future<ProgramDetail> fetchProgramDetail(String programId) async {
    final row = await _client
        .from('programs')
        .select(_programDetailSelect)
        .eq('id', programId)
        .single();
    return ProgramDetail.fromJson(row);
  }

  /// Programı hareketleriyle birlikte tek işlemde kaydeder
  /// (`save_user_program` RPC). [programId] null ise yeni program oluşturur.
  /// Kaydedilen programın id'sini döndürür.
  Future<String> saveProgram({
    String? programId,
    required String name,
    required FitnessGoal category,
    required String? targetMuscles,
    required int? durationMin,
    required List<ProgramExercise> exercises,
  }) async {
    final id = await _client.rpc<String>(
      'save_user_program',
      params: {
        'p_program_id': programId,
        'p_name': name.trim(),
        'p_category': category.dbValue,
        'p_target_muscles': targetMuscles,
        'p_duration_min': durationMin,
        'p_exercises': [for (final e in exercises) e.toRpcJson()],
      },
    );
    return id;
  }

  /// Kullanıcı programını siler (hareketleri cascade ile silinir; geçmiş
  /// antrenmanlarda program_id null'a çekilir, kayıtlar korunur).
  Future<void> deleteProgram(String programId) async {
    await _client
        .from('programs')
        .delete()
        .eq('id', programId)
        .eq('is_template', false);
  }

  // ---------------------------------------------------------------------------
  // Antrenman kayıtları
  // ---------------------------------------------------------------------------

  /// Aralıkta tamamlanmış (finished_at dolu) antrenman sayısı.
  Future<int> countCompletedWorkouts(String userId, DateRange range) async {
    return _client
        .from('workout_logs')
        .count(CountOption.exact)
        .eq('user_id', userId)
        .not('finished_at', 'is', null)
        .gte('started_at', range.startUtcIso)
        .lt('started_at', range.endUtcIso);
  }

  /// Aralıkta başlamış ve tamamlanmış antrenmanlar (istatistikler için).
  Future<List<WorkoutLog>> fetchFinishedWorkouts(
    String userId,
    DateRange range,
  ) async {
    final rows = await _client
        .from('workout_logs')
        .select()
        .eq('user_id', userId)
        .not('finished_at', 'is', null)
        .gte('started_at', range.startUtcIso)
        .lt('started_at', range.endUtcIso);
    return rows.map(WorkoutLog.fromJson).toList();
  }

  /// En son TAMAMLANMIŞ antrenman.
  Future<WorkoutLog?> fetchLastFinishedWorkout(String userId) async {
    final row = await _client
        .from('workout_logs')
        .select()
        .eq('user_id', userId)
        .not('finished_at', 'is', null)
        .order('started_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return row == null ? null : WorkoutLog.fromJson(row);
  }

  /// Son [activeWorkoutMaxAge] içinde başlamış, bitmemiş antrenman.
  Future<WorkoutLog?> fetchActiveWorkout(String userId) async {
    final since = DateTime.now().subtract(activeWorkoutMaxAge);
    final row = await _client
        .from('workout_logs')
        .select('*, programs(name)')
        .eq('user_id', userId)
        .isFilter('finished_at', null)
        .gte('started_at', since.toUtc().toIso8601String())
        .order('started_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return row == null ? null : WorkoutLog.fromJson(row);
  }

  Future<WorkoutLog> fetchWorkoutLog(String workoutLogId) async {
    final row = await _client
        .from('workout_logs')
        .select('*, programs(name)')
        .eq('id', workoutLogId)
        .single();
    return WorkoutLog.fromJson(row);
  }

  /// Sıradaki program: en son yapılan programdan sonraki program
  /// (aynı grup içinde: kullanıcı programları ya da hazır programlar).
  /// Hiç antrenman yoksa Full Body hazır programı.
  Future<WorkoutProgram?> fetchNextProgram(String userId) async {
    final results = await Future.wait<Object?>([
      fetchPrograms(),
      fetchLastFinishedWorkout(userId),
    ]);
    final programs = results[0] as List<WorkoutProgram>;
    final last = results[1] as WorkoutLog?;
    if (programs.isEmpty) return null;

    final lastProgram = programs
        .where((p) => p.id == last?.programId)
        .firstOrNull;
    if (lastProgram == null) {
      return programs.where((p) => p.id == fullBodyTemplateId).firstOrNull ??
          programs.where((p) => p.isTemplate).firstOrNull ??
          programs.first;
    }
    final group = programs
        .where((p) => p.isTemplate == lastProgram.isTemplate)
        .toList();
    final index = group.indexWhere((p) => p.id == lastProgram.id);
    return group[(index + 1) % group.length];
  }

  /// Antrenman oturumu başlatır (workout_logs satırı oluşturur).
  Future<WorkoutLog> startWorkout(String userId, String programId) async {
    final row = await _client
        .from('workout_logs')
        .insert({
          'user_id': userId,
          'program_id': programId,
          'started_at': DateTime.now().toUtc().toIso8601String(),
        })
        .select('*, programs(name)')
        .single();
    return WorkoutLog.fromJson(row);
  }

  Future<void> finishWorkout(
    String workoutLogId, {
    required DateTime finishedAt,
    required int durationMin,
    required int caloriesBurned,
  }) async {
    await _client
        .from('workout_logs')
        .update({
          'finished_at': finishedAt.toUtc().toIso8601String(),
          'duration_min': durationMin,
          'calories_burned': caloriesBurned,
        })
        .eq('id', workoutLogId);
  }

  /// Antrenmanı (ve set kayıtlarını, cascade ile) siler.
  Future<void> deleteWorkout(String workoutLogId) async {
    await _client.from('workout_logs').delete().eq('id', workoutLogId);
  }

  // ---------------------------------------------------------------------------
  // Set kayıtları
  // ---------------------------------------------------------------------------

  Future<List<SetLog>> fetchSetLogs(String workoutLogId) async {
    final rows = await _client
        .from('set_logs')
        .select()
        .eq('workout_log_id', workoutLogId)
        .order('created_at', ascending: true);
    return rows.map(SetLog.fromJson).toList();
  }

  Future<SetLog> addSetLog(SetLog log) async {
    final row = await _client
        .from('set_logs')
        .insert(log.toJson())
        .select()
        .single();
    return SetLog.fromJson(row);
  }

  Future<void> updateSetLog(String setLogId, {int? reps, double? weightKg}) {
    return _client
        .from('set_logs')
        .update({'reps': reps, 'weight_kg': weightKg})
        .eq('id', setLogId);
  }

  Future<void> deleteSetLog(String setLogId) {
    return _client.from('set_logs').delete().eq('id', setLogId);
  }

  /// Verilen hareketler için, [excludeWorkoutLogId] dışındaki en son
  /// tamamlanmış setin ağırlık ve tekrarı (varsayılan değer olarak kullanılır).
  Future<Map<String, LastSetValues>> fetchLastSetValues(
    String userId,
    List<String> exerciseIds, {
    String? excludeWorkoutLogId,
  }) async {
    if (exerciseIds.isEmpty) return const {};
    var query = _client
        .from('set_logs')
        .select(
          'exercise_id, weight_kg, reps, created_at, workout_logs!inner(user_id)',
        )
        .eq('workout_logs.user_id', userId)
        .inFilter('exercise_id', exerciseIds)
        .eq('completed', true);
    if (excludeWorkoutLogId != null) {
      query = query.neq('workout_log_id', excludeWorkoutLogId);
    }
    final rows = await query.order('created_at', ascending: false).limit(500);

    final result = <String, LastSetValues>{};
    for (final r in rows) {
      final id = r['exercise_id'] as String;
      result.putIfAbsent(
        id,
        () => (
          weightKg: (r['weight_kg'] as num?)?.toDouble(),
          reps: (r['reps'] as num?)?.toInt(),
        ),
      );
    }
    return result;
  }
}
