import 'package:intl/intl.dart';

import '../../../../core/models/fitness_enums.dart';

/// `profiles` tablosu satırı.
class UserProfile {
  const UserProfile({
    required this.id,
    this.fullName,
    this.avatarUrl,
    this.birthDate,
    this.heightCm,
    this.weightKg,
    this.gender,
    this.goal,
    this.level,
    this.dailyCalorieGoal,
    this.proteinGoalG,
    this.carbGoalG,
    this.fatGoalG,
    this.waterGoalMl,
    this.weeklyWorkoutGoal = 4,
    this.isPremium = false,
    this.onboardingCompleted = false,
  });

  final String id;
  final String? fullName;
  final String? avatarUrl;
  final DateTime? birthDate;
  final double? heightCm;
  final double? weightKg;
  final Gender? gender;
  final FitnessGoal? goal;
  final FitnessLevel? level;
  final int? dailyCalorieGoal;
  final int? proteinGoalG;
  final int? carbGoalG;
  final int? fatGoalG;
  final int? waterGoalMl;
  final int weeklyWorkoutGoal;
  final bool isPremium;
  final bool onboardingCompleted;

  /// "Ahmet Yılmaz" -> "Ahmet"
  String get firstName {
    final name = fullName?.trim() ?? '';
    if (name.isEmpty) return 'Sporcu';
    return name.split(RegExp(r'\s+')).first;
  }

  /// "Ahmet Yılmaz" -> "A" (avatar yoksa gösterilir).
  String get initial {
    final name = fullName?.trim() ?? '';
    if (name.isEmpty) return '?';
    final first = String.fromCharCode(name.runes.first);
    // Türkçe: "i" büyük harfe "İ" olarak çevrilmeli.
    return first == 'i' ? 'İ' : first.toUpperCase();
  }

  static final _dateFormat = DateFormat('yyyy-MM-dd');

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final birth = json['birth_date'] as String?;
    return UserProfile(
      id: json['id'] as String,
      fullName: json['full_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      birthDate: birth == null ? null : DateTime.parse(birth),
      heightCm: (json['height_cm'] as num?)?.toDouble(),
      weightKg: (json['weight_kg'] as num?)?.toDouble(),
      gender: Gender.fromDb(json['gender'] as String?),
      goal: FitnessGoal.fromDb(json['goal'] as String?),
      level: FitnessLevel.fromDb(json['level'] as String?),
      dailyCalorieGoal: (json['daily_calorie_goal'] as num?)?.toInt(),
      proteinGoalG: (json['protein_goal_g'] as num?)?.toInt(),
      carbGoalG: (json['carb_goal_g'] as num?)?.toInt(),
      fatGoalG: (json['fat_goal_g'] as num?)?.toInt(),
      waterGoalMl: (json['water_goal_ml'] as num?)?.toInt(),
      weeklyWorkoutGoal: (json['weekly_workout_goal'] as num?)?.toInt() ?? 4,
      isPremium: json['is_premium'] as bool? ?? false,
      onboardingCompleted: json['onboarding_completed'] as bool? ?? false,
    );
  }

  /// Güncellenebilir alanlar (`id` ve `is_premium` hariç; is_premium
  /// istemciden değiştirilemez, veritabanı trigger'ı bunu engeller).
  Map<String, dynamic> toJson() => {
    'full_name': fullName,
    'avatar_url': avatarUrl,
    'birth_date': birthDate == null ? null : _dateFormat.format(birthDate!),
    'height_cm': heightCm,
    'weight_kg': weightKg,
    'gender': gender?.dbValue,
    'goal': goal?.dbValue,
    'level': level?.dbValue,
    'daily_calorie_goal': dailyCalorieGoal,
    'protein_goal_g': proteinGoalG,
    'carb_goal_g': carbGoalG,
    'fat_goal_g': fatGoalG,
    'water_goal_ml': waterGoalMl,
    'weekly_workout_goal': weeklyWorkoutGoal,
    'onboarding_completed': onboardingCompleted,
  };

  UserProfile copyWith({
    String? fullName,
    String? avatarUrl,
    DateTime? birthDate,
    double? heightCm,
    double? weightKg,
    Gender? gender,
    FitnessGoal? goal,
    FitnessLevel? level,
    int? dailyCalorieGoal,
    int? proteinGoalG,
    int? carbGoalG,
    int? fatGoalG,
    int? waterGoalMl,
    int? weeklyWorkoutGoal,
    bool? onboardingCompleted,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      birthDate: birthDate ?? this.birthDate,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      gender: gender ?? this.gender,
      goal: goal ?? this.goal,
      level: level ?? this.level,
      dailyCalorieGoal: dailyCalorieGoal ?? this.dailyCalorieGoal,
      proteinGoalG: proteinGoalG ?? this.proteinGoalG,
      carbGoalG: carbGoalG ?? this.carbGoalG,
      fatGoalG: fatGoalG ?? this.fatGoalG,
      waterGoalMl: waterGoalMl ?? this.waterGoalMl,
      weeklyWorkoutGoal: weeklyWorkoutGoal ?? this.weeklyWorkoutGoal,
      isPremium: isPremium,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }
}
