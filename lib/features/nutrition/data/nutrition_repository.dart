import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../../core/utils/date_ranges.dart';
import 'models/daily_nutrition.dart';
import 'models/meal.dart';

final nutritionRepositoryProvider = Provider<NutritionRepository>(
  (ref) => NutritionRepository(ref.watch(supabaseClientProvider)),
);

class NutritionRepository {
  NutritionRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'meals';

  Future<List<Meal>> fetchMeals(String userId, DateRange range) async {
    final rows = await _client
        .from(_table)
        .select()
        .eq('user_id', userId)
        .gte('eaten_at', range.startUtcIso)
        .lt('eaten_at', range.endUtcIso)
        .order('eaten_at', ascending: true);
    return rows.map(Meal.fromJson).toList();
  }

  /// Verilen günün (yerel saat) kalori/makro toplamı.
  Future<DailyNutrition> fetchDailySummary(String userId, DateTime day) async {
    final meals = await fetchMeals(userId, DateRange.day(day));
    return DailyNutrition.fromMeals(meals);
  }

  Future<Meal> addMeal(Meal meal) async {
    final row = await _client
        .from(_table)
        .insert(meal.toJson())
        .select()
        .single();
    return Meal.fromJson(row);
  }

  Future<void> deleteMeal(String mealId) async {
    await _client.from(_table).delete().eq('id', mealId);
  }
}
