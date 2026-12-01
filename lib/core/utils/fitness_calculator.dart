import 'dart:math' as math;

import '../models/fitness_enums.dart';

/// Günlük beslenme hedefleri.
class NutritionGoals {
  const NutritionGoals({
    required this.calories,
    required this.proteinG,
    required this.carbG,
    required this.fatG,
    required this.waterMl,
  });

  final int calories;
  final int proteinG;
  final int carbG;
  final int fatG;
  final int waterMl;

  NutritionGoals copyWith({
    int? calories,
    int? proteinG,
    int? carbG,
    int? fatG,
    int? waterMl,
  }) {
    return NutritionGoals(
      calories: calories ?? this.calories,
      proteinG: proteinG ?? this.proteinG,
      carbG: carbG ?? this.carbG,
      fatG: fatG ?? this.fatG,
      waterMl: waterMl ?? this.waterMl,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is NutritionGoals &&
      other.calories == calories &&
      other.proteinG == proteinG &&
      other.carbG == carbG &&
      other.fatG == fatG &&
      other.waterMl == waterMl;

  @override
  int get hashCode => Object.hash(calories, proteinG, carbG, fatG, waterMl);
}

/// Kalori ve makro hesaplamaları. Saf (yan etkisiz) fonksiyonlardır,
/// bu yüzden kolayca test edilebilir.
abstract final class FitnessCalculator {
  /// Güvenlik için alt sınır: bu değerin altında kalori önerilmez.
  static const int minimumCalories = 1200;

  static const int fatLossAdjustment = -400;
  static const int muscleGainAdjustment = 300;

  /// Doğum tarihinden bugünkü yaş.
  static int ageFromBirthDate(DateTime birthDate, {DateTime? now}) {
    final today = now ?? DateTime.now();
    var age = today.year - birthDate.year;
    final hadBirthday =
        today.month > birthDate.month ||
        (today.month == birthDate.month && today.day >= birthDate.day);
    if (!hadBirthday) age--;
    return age;
  }

  /// Mifflin-St Jeor bazal metabolizma hızı (kcal/gün).
  /// Erkek: 10·kg + 6.25·cm − 5·yaş + 5
  /// Kadın: 10·kg + 6.25·cm − 5·yaş − 161
  /// Belirtilmemiş: iki sabitin ortalaması (−78).
  static double bmr({
    required Gender gender,
    required double weightKg,
    required double heightCm,
    required int age,
  }) {
    final base = 10 * weightKg + 6.25 * heightCm - 5 * age;
    return switch (gender) {
      Gender.male => base + 5,
      Gender.female => base - 161,
      Gender.other => base - 78,
    };
  }

  /// Haftalık antrenman gün sayısına göre aktivite katsayısı.
  static double activityFactor(int workoutDaysPerWeek) {
    return switch (workoutDaysPerWeek) {
      <= 1 => 1.2, // hareketsiz
      2 => 1.375, // hafif aktif
      3 => 1.45,
      4 => 1.55, // orta aktif
      5 => 1.65,
      6 => 1.725, // çok aktif
      _ => 1.8, // 7 gün
    };
  }

  /// Toplam günlük enerji harcaması (BMR × aktivite katsayısı).
  static double tdee({required double bmr, required int workoutDaysPerWeek}) =>
      bmr * activityFactor(workoutDaysPerWeek);

  /// Hedefe göre günlük kalori: yağ yakma −400, kas kazanımı +300.
  /// 10'un katına yuvarlanır ve [minimumCalories] altına inmez.
  static int dailyCalories({required double tdee, required FitnessGoal goal}) {
    final adjustment = switch (goal) {
      FitnessGoal.fatLoss => fatLossAdjustment,
      FitnessGoal.muscleGain => muscleGainAdjustment,
      FitnessGoal.general => 0,
    };
    final kcal = _roundTo(tdee + adjustment, 10);
    return math.max(kcal, minimumCalories);
  }

  /// Protein: kas kazanımında kilo × 2 g, diğer hedeflerde kilo × 1.8 g.
  static int proteinGrams({
    required double weightKg,
    required FitnessGoal goal,
  }) {
    final perKg = goal == FitnessGoal.muscleGain ? 2.0 : 1.8;
    return (weightKg * perKg).round();
  }

  /// Yağ: kalorinin %25'i (1 g yağ = 9 kcal).
  static int fatGrams(int calories) => (calories * 0.25 / 9).round();

  /// Karbonhidrat: protein ve yağdan kalan kalori (1 g = 4 kcal).
  static int carbGrams({
    required int calories,
    required int proteinG,
    required int fatG,
  }) {
    final remaining = calories - proteinG * 4 - fatG * 9;
    return math.max(0, (remaining / 4).round());
  }

  /// Su: kilo × 35 ml, 50 ml'nin katına yuvarlanır.
  static int waterMl(double weightKg) => _roundTo(weightKg * 35, 50);

  /// Tüm hedefleri tek seferde hesaplar.
  static NutritionGoals calculateGoals({
    required Gender gender,
    required DateTime birthDate,
    required double heightCm,
    required double weightKg,
    required FitnessGoal goal,
    required int workoutDaysPerWeek,
    DateTime? now,
  }) {
    final age = ageFromBirthDate(birthDate, now: now);
    final bmrValue = bmr(
      gender: gender,
      weightKg: weightKg,
      heightCm: heightCm,
      age: age,
    );
    final calories = dailyCalories(
      tdee: tdee(bmr: bmrValue, workoutDaysPerWeek: workoutDaysPerWeek),
      goal: goal,
    );
    final protein = proteinGrams(weightKg: weightKg, goal: goal);
    final fat = fatGrams(calories);
    return NutritionGoals(
      calories: calories,
      proteinG: protein,
      fatG: fat,
      carbG: carbGrams(calories: calories, proteinG: protein, fatG: fat),
      waterMl: waterMl(weightKg),
    );
  }

  /// Ağırlık antrenmanı için ortalama MET değeri.
  static const double strengthTrainingMet = 5;

  /// Tahmini yakılan kalori: MET × kilo × saat.
  static int workoutCalories({
    required double weightKg,
    required Duration duration,
    double met = strengthTrainingMet,
  }) {
    final hours = duration.inSeconds / 3600;
    return (met * weightKg * hours).round();
  }

  static int _roundTo(num value, int step) => (value / step).round() * step;
}
