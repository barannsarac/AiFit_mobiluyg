import 'package:intl/intl.dart';

import '../../../../core/models/fitness_enums.dart';
import '../../../../core/utils/fitness_calculator.dart';

/// Onboarding sonunda `profiles` tablosuna yazılan alanlar.
/// (full_name, avatar_url gibi diğer alanlara dokunmaz.)
class OnboardingProfileData {
  const OnboardingProfileData({
    required this.gender,
    required this.birthDate,
    required this.heightCm,
    required this.weightKg,
    required this.goal,
    required this.level,
    required this.weeklyWorkoutGoal,
    required this.nutritionGoals,
  });

  final Gender gender;
  final DateTime birthDate;
  final double heightCm;
  final double weightKg;
  final FitnessGoal goal;
  final FitnessLevel level;
  final int weeklyWorkoutGoal;
  final NutritionGoals nutritionGoals;

  Map<String, dynamic> toJson() => {
    'gender': gender.dbValue,
    'birth_date': DateFormat('yyyy-MM-dd').format(birthDate),
    'height_cm': heightCm,
    'weight_kg': weightKg,
    'goal': goal.dbValue,
    'level': level.dbValue,
    'weekly_workout_goal': weeklyWorkoutGoal,
    'daily_calorie_goal': nutritionGoals.calories,
    'protein_goal_g': nutritionGoals.proteinG,
    'carb_goal_g': nutritionGoals.carbG,
    'fat_goal_g': nutritionGoals.fatG,
    'water_goal_ml': nutritionGoals.waterMl,
    'onboarding_completed': true,
  };
}
