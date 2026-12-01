import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../data/models/set_log.dart';
import '../data/models/workout_log.dart';
import '../data/workout_repository.dart';

class WorkoutSummary {
  const WorkoutSummary({required this.log, required this.sets});

  final WorkoutLog log;
  final List<SetLog> sets;

  int get completedSets => sets.where((s) => s.completed).length;

  /// Toplam hacim: ağırlık × tekrar (kg).
  double get totalVolumeKg =>
      sets.where((s) => s.completed).fold(0.0, (sum, s) => sum + s.volume);

  int get durationMin => log.durationMin ?? 0;
  int get calories => log.caloriesBurned ?? 0;
}

final workoutSummaryProvider = FutureProvider.autoDispose
    .family<WorkoutSummary, String>((ref, workoutLogId) async {
      ref.watch(currentUserIdProvider);
      final repo = ref.watch(workoutRepositoryProvider);
      final results = await Future.wait<Object?>([
        repo.fetchWorkoutLog(workoutLogId),
        repo.fetchSetLogs(workoutLogId),
      ]);
      return WorkoutSummary(
        log: results[0]! as WorkoutLog,
        sets: results[1]! as List<SetLog>,
      );
    });
