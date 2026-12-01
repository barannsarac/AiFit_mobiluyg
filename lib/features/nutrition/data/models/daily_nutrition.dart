import 'meal.dart';

/// Bir günün toplam kalori ve makroları.
class DailyNutrition {
  const DailyNutrition({
    this.calories = 0,
    this.proteinG = 0,
    this.carbG = 0,
    this.fatG = 0,
  });

  final int calories;
  final double proteinG;
  final double carbG;
  final double fatG;

  factory DailyNutrition.fromMeals(Iterable<Meal> meals) {
    var calories = 0;
    var protein = 0.0, carb = 0.0, fat = 0.0;
    for (final m in meals) {
      calories += m.calories;
      protein += m.proteinG;
      carb += m.carbG;
      fat += m.fatG;
    }
    return DailyNutrition(
      calories: calories,
      proteinG: protein,
      carbG: carb,
      fatG: fat,
    );
  }
}
