import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../../core/utils/date_ranges.dart';
import '../../home/application/home_providers.dart';
import '../../profile/data/profile_repository.dart';
import '../data/models/meal.dart';
import '../data/models/water_log.dart';
import '../data/nutrition_repository.dart';
import '../data/water_repository.dart';

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Beslenme ekranında seçili gün (yerel saat, 00:00).
final selectedNutritionDateProvider =
    NotifierProvider<SelectedNutritionDate, DateTime>(
      SelectedNutritionDate.new,
    );

class SelectedNutritionDate extends Notifier<DateTime> {
  @override
  DateTime build() => _dateOnly(DateTime.now());

  bool get isToday => state == _dateOnly(DateTime.now());

  void previous() => state = DateTime(state.year, state.month, state.day - 1);

  /// Gelecek günlere geçilemez.
  void next() {
    if (!isToday) state = DateTime(state.year, state.month, state.day + 1);
  }
}

/// Seçili günün makro girişleri (eskiden yeniye).
final mealsForSelectedDateProvider = FutureProvider.autoDispose<List<Meal>>((
  ref,
) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) throw const NotSignedInException();
  final day = ref.watch(selectedNutritionDateProvider);
  return ref
      .watch(nutritionRepositoryProvider)
      .fetchMeals(userId, DateRange.day(day));
});

/// Seçili günün su kayıtları (eskiden yeniye).
final waterLogsForSelectedDateProvider =
    FutureProvider.autoDispose<List<WaterLog>>((ref) {
      final userId = ref.watch(currentUserIdProvider);
      if (userId == null) throw const NotSignedInException();
      final day = ref.watch(selectedNutritionDateProvider);
      return ref
          .watch(waterRepositoryProvider)
          .fetchLogs(userId, DateRange.day(day));
    });

final nutritionActionsProvider = Provider<NutritionActions>(
  NutritionActions.new,
);

/// Beslenme ekranındaki yazma işlemleri. Her değişiklikten sonra hem bu
/// ekranın hem Ana Sayfa'nın (kalori, protein, su kartları) verisi yenilenir.
class NutritionActions {
  NutritionActions(this._ref);

  final Ref _ref;

  String get _userId {
    final id = _ref.read(currentUserIdProvider);
    if (id == null) throw const NotSignedInException();
    return id;
  }

  /// Seçili günün tarihi + şu anki saat.
  DateTime _timestampForSelectedDay() {
    final day = _ref.read(selectedNutritionDateProvider);
    final now = DateTime.now();
    return DateTime(
      day.year,
      day.month,
      day.day,
      now.hour,
      now.minute,
      now.second,
    );
  }

  Future<void> addMacros({
    required double proteinG,
    required double carbG,
    required double fatG,
    String? note,
  }) async {
    final name = (note?.trim().isEmpty ?? true) ? 'Makro girişi' : note!.trim();
    await _ref
        .read(nutritionRepositoryProvider)
        .addMeal(
          Meal(
            userId: _userId,
            name: name,
            calories: caloriesFor(proteinG: proteinG, carbG: carbG, fatG: fatG),
            proteinG: proteinG,
            carbG: carbG,
            fatG: fatG,
            eatenAt: _timestampForSelectedDay(),
          ),
        );
    _ref.invalidate(mealsForSelectedDateProvider);
    _ref.invalidate(homeDashboardProvider);
  }

  Future<void> deleteMeal(String mealId) async {
    await _ref.read(nutritionRepositoryProvider).deleteMeal(mealId);
    _ref.invalidate(mealsForSelectedDateProvider);
    _ref.invalidate(homeDashboardProvider);
  }

  Future<void> addWater(int amountMl) async {
    await _ref
        .read(waterRepositoryProvider)
        .addWater(_userId, amountMl, loggedAt: _timestampForSelectedDay());
    _invalidateWater();
  }

  /// Seçili günün son su kaydını siler.
  Future<void> removeLastWater(WaterLog last) async {
    await _ref.read(waterRepositoryProvider).deleteLog(last.id!);
    _invalidateWater();
  }

  Future<void> updateGoals({
    required int calories,
    required int proteinG,
    required int carbG,
    required int fatG,
    required int waterMl,
  }) async {
    await _ref
        .read(profileRepositoryProvider)
        .updateNutritionGoals(
          _userId,
          calories: calories,
          proteinG: proteinG,
          carbG: carbG,
          fatG: fatG,
          waterMl: waterMl,
        );
    // Ana Sayfa panosu profili izlediği için o da yenilenir.
    _ref.invalidate(currentProfileProvider);
  }

  void _invalidateWater() {
    _ref.invalidate(waterLogsForSelectedDateProvider);
    _ref.invalidate(todayWaterProvider);
  }

  /// protein × 4 + karbonhidrat × 4 + yağ × 9
  static int caloriesFor({
    required double proteinG,
    required double carbG,
    required double fatG,
  }) => (proteinG * 4 + carbG * 4 + fatG * 9).round();
}
