import 'package:flutter_test/flutter_test.dart';

import 'package:aifit/core/models/fitness_enums.dart';
import 'package:aifit/core/utils/date_ranges.dart';
import 'package:aifit/core/utils/fitness_calculator.dart';

void main() {
  final now = DateTime(2026, 11, 22);

  group('FitnessCalculator', () {
    test('yaş, doğum günü henüz gelmediyse bir eksik hesaplanır', () {
      expect(
        FitnessCalculator.ageFromBirthDate(DateTime(1996, 11, 22), now: now),
        30,
      );
      expect(
        FitnessCalculator.ageFromBirthDate(DateTime(1996, 11, 23), now: now),
        29,
      );
    });

    test('Mifflin-St Jeor BMR', () {
      // 10*80 + 6.25*180 - 5*30 = 1775
      expect(
        FitnessCalculator.bmr(
          gender: Gender.male,
          weightKg: 80,
          heightCm: 180,
          age: 30,
        ),
        1780,
      );
      expect(
        FitnessCalculator.bmr(
          gender: Gender.female,
          weightKg: 80,
          heightCm: 180,
          age: 30,
        ),
        1614,
      );
    });

    test('kas kazanımı: +300 kcal, protein kilo x 2', () {
      final g = FitnessCalculator.calculateGoals(
        gender: Gender.male,
        birthDate: DateTime(1996, 1, 1),
        heightCm: 180,
        weightKg: 80,
        goal: FitnessGoal.muscleGain,
        workoutDaysPerWeek: 4,
        now: now,
      );
      // BMR 1780 x 1.55 = 2759 + 300 = 3059 -> 3060
      expect(g.calories, 3060);
      expect(g.proteinG, 160);
      expect(g.fatG, 85); // 3060 * 0.25 / 9
      expect(g.carbG, 414); // (3060 - 640 - 765) / 4
      expect(g.waterMl, 2800); // 80 * 35
    });

    test('yağ yakma: -400 kcal, protein kilo x 1.8, alt sınır 1200', () {
      final g = FitnessCalculator.calculateGoals(
        gender: Gender.female,
        birthDate: DateTime(1996, 1, 1),
        heightCm: 165,
        weightKg: 60,
        goal: FitnessGoal.fatLoss,
        workoutDaysPerWeek: 3,
        now: now,
      );
      // 600 + 1031.25 - 150 - 161 = 1320.25 x 1.45 = 1914.4 - 400 = 1514 -> 1510
      expect(g.calories, 1510);
      expect(g.proteinG, 108);

      final tiny = FitnessCalculator.dailyCalories(
        tdee: 1300,
        goal: FitnessGoal.fatLoss,
      );
      expect(tiny, FitnessCalculator.minimumCalories);
    });
  });

  group('DateRange', () {
    test('hafta Pazartesi başlar', () {
      final week = DateRange.thisWeek(now: DateTime(2026, 11, 22, 15)); // Pazar
      expect(week.start, DateTime(2026, 11, 16));
      expect(week.end, DateTime(2026, 11, 23));
    });

    test('bugün yerel gece yarısından başlar', () {
      final day = DateRange.today(now: DateTime(2026, 11, 22, 23, 59));
      expect(day.start, DateTime(2026, 11, 22));
      expect(day.end, DateTime(2026, 11, 23));
    });
  });
}
