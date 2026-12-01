import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../../core/utils/date_ranges.dart';
import '../../nutrition/application/nutrition_providers.dart';
import '../../nutrition/data/models/daily_nutrition.dart';
import '../../nutrition/data/nutrition_repository.dart';
import '../../nutrition/data/water_repository.dart';
import '../../profile/data/models/user_profile.dart';
import '../../profile/data/profile_repository.dart';
import '../../progress/data/models/weight_log.dart';
import '../../progress/data/weight_repository.dart';
import '../../workouts/data/models/workout_log.dart';
import '../../workouts/data/models/workout_program.dart';
import '../../workouts/data/workout_repository.dart';

/// Ana Sayfa'da gösterilen veriler (su hariç; o ayrı ve anlık güncellenir).
class HomeDashboard {
  const HomeDashboard({
    required this.profile,
    required this.nutrition,
    required this.workoutsThisWeek,
    required this.latestWeight,
    required this.nextProgram,
    this.activeWorkout,
  });

  final UserProfile? profile;
  final DailyNutrition nutrition;
  final int workoutsThisWeek;
  final WeightLog? latestWeight;
  final WorkoutProgram? nextProgram;

  /// Bitmemiş (devam eden) antrenman, varsa.
  final WorkoutLog? activeWorkout;
}

final homeDashboardProvider = FutureProvider.autoDispose<HomeDashboard>((
  ref,
) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) throw const NotSignedInException();

  final now = DateTime.now();
  final workouts = ref.watch(workoutRepositoryProvider);

  // Sorgular paralel çalışır.
  final results = await Future.wait<Object?>([
    ref.watch(currentProfileProvider.future),
    ref.watch(nutritionRepositoryProvider).fetchDailySummary(userId, now),
    workouts.countCompletedWorkouts(userId, DateRange.thisWeek(now: now)),
    ref.watch(weightRepositoryProvider).fetchLatest(userId),
    workouts.fetchNextProgram(userId),
    workouts.fetchActiveWorkout(userId),
  ]);

  return HomeDashboard(
    profile: results[0] as UserProfile?,
    nutrition: results[1]! as DailyNutrition,
    workoutsThisWeek: results[2]! as int,
    latestWeight: results[3] as WeightLog?,
    nextProgram: results[4] as WorkoutProgram?,
    activeWorkout: results[5] as WorkoutLog?,
  );
});

/// Bugün içilen toplam su (ml). [TodayWaterNotifier.add] arayüzü
/// beklemeden (iyimser) günceller, hata olursa geri alır.
final todayWaterProvider =
    AsyncNotifierProvider.autoDispose<TodayWaterNotifier, int>(
      TodayWaterNotifier.new,
    );

class TodayWaterNotifier extends AsyncNotifier<int> {
  @override
  Future<int> build() async {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) throw const NotSignedInException();
    return ref
        .watch(waterRepositoryProvider)
        .fetchTotalMl(userId, DateRange.today());
  }

  Future<void> add(int amountMl) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) throw const NotSignedInException();

    state = AsyncData((state.value ?? 0) + amountMl);
    try {
      await ref.read(waterRepositoryProvider).addWater(userId, amountMl);
      // Beslenme ekranındaki su kartı da güncellensin.
      ref.invalidate(waterLogsForSelectedDateProvider);
    } catch (_) {
      if (ref.mounted) state = AsyncData((state.value ?? amountMl) - amountMl);
      rethrow;
    }
  }
}
