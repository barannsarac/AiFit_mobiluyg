import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../data/models/workout_log.dart';
import '../data/models/workout_program.dart';
import '../data/workout_repository.dart';

/// Tüm programlar (kullanıcınınkiler + hazırlar).
final programsProvider = FutureProvider.autoDispose<List<WorkoutProgram>>((
  ref,
) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) throw const NotSignedInException();
  return ref.watch(workoutRepositoryProvider).fetchPrograms();
});

/// Program detayı (hareketleriyle).
final programDetailProvider = FutureProvider.autoDispose
    .family<ProgramDetail, String>((ref, programId) {
      ref.watch(currentUserIdProvider);
      return ref.watch(workoutRepositoryProvider).fetchProgramDetail(programId);
    });

/// Devam eden (bitmemiş) antrenman; yoksa null.
final activeWorkoutProvider = FutureProvider.autoDispose<WorkoutLog?>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;
  return ref.watch(workoutRepositoryProvider).fetchActiveWorkout(userId);
});
