import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../../core/utils/fitness_calculator.dart';
import '../../home/application/home_providers.dart';
import '../../profile/data/profile_repository.dart';
import '../../progress/data/weight_repository.dart';
import '../data/models/workout_log.dart';
import '../data/workout_repository.dart';
import 'workout_providers.dart';

final workoutSessionServiceProvider = Provider<WorkoutSessionService>(
  WorkoutSessionService.new,
);

/// Antrenman bitirilirken hesaplanan değerler.
class WorkoutTotals {
  const WorkoutTotals({required this.durationMin, required this.calories});

  final int durationMin;
  final int calories;
}

/// Antrenman oturumunun yaşam döngüsü: başlat, bitir, iptal et.
/// (Supabase erişimi repository'ler üzerinden.)
class WorkoutSessionService {
  WorkoutSessionService(this._ref);

  final Ref _ref;

  /// Varsayılan kilo (kullanıcının hiç kilo kaydı yoksa).
  static const fallbackWeightKg = 70.0;

  WorkoutRepository get _workouts => _ref.read(workoutRepositoryProvider);

  String get _userId {
    final id = _ref.read(currentUserIdProvider);
    if (id == null) throw const NotSignedInException();
    return id;
  }

  Future<WorkoutLog?> fetchActive() => _workouts.fetchActiveWorkout(_userId);

  /// Yeni oturum başlatır ve workout_logs id'sini döndürür.
  Future<String> start(String programId) async {
    final log = await _workouts.startWorkout(_userId, programId);
    _ref.invalidate(activeWorkoutProvider);
    _ref.invalidate(homeDashboardProvider);
    return log.id!;
  }

  /// Oturumu bitirir: süre ve tahmini kaloriyi hesaplayıp yazar.
  Future<WorkoutTotals> finish(String workoutLogId, DateTime startedAt) async {
    final now = DateTime.now();
    final elapsed = now.difference(startedAt);
    final weightKg = await _currentWeightKg();
    final totals = WorkoutTotals(
      durationMin: math.max(1, (elapsed.inSeconds / 60).round()),
      calories: FitnessCalculator.workoutCalories(
        weightKg: weightKg,
        duration: elapsed,
      ),
    );
    await _workouts.finishWorkout(
      workoutLogId,
      finishedAt: now,
      durationMin: totals.durationMin,
      caloriesBurned: totals.calories,
    );
    _invalidateAfterChange();
    return totals;
  }

  /// Oturumu siler (set kayıtlarıyla birlikte).
  Future<void> cancel(String workoutLogId) async {
    await _workouts.deleteWorkout(workoutLogId);
    _invalidateAfterChange();
  }

  /// Yeni antrenmana geçerken eskisini kapatır: hiç set yoksa siler,
  /// set varsa yapılanlarla birlikte bitmiş olarak kaydeder.
  Future<void> closeAbandoned(WorkoutLog log) async {
    final sets = await _workouts.fetchSetLogs(log.id!);
    if (sets.isEmpty) {
      await cancel(log.id!);
    } else {
      await finish(log.id!, log.startedAt);
    }
  }

  Future<double> _currentWeightKg() async {
    try {
      final latest = await _ref
          .read(weightRepositoryProvider)
          .fetchLatest(_userId);
      if (latest != null) return latest.weightKg;
      final profile = await _ref.read(currentProfileProvider.future);
      return profile?.weightKg ?? fallbackWeightKg;
    } catch (_) {
      return fallbackWeightKg;
    }
  }

  void _invalidateAfterChange() {
    _ref.invalidate(activeWorkoutProvider);
    _ref.invalidate(homeDashboardProvider);
  }
}
