import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/fitness_enums.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../core/utils/fitness_calculator.dart';
import '../../profile/data/models/onboarding_profile_data.dart';
import '../../profile/data/profile_repository.dart';
import '../../progress/data/weight_repository.dart';

/// Özet ekranında düzenlenebilen hedef alanları (adım ve sınırlarıyla).
enum GoalField {
  calories(50, 1200, 6000),
  protein(5, 30, 400),
  carb(5, 0, 900),
  fat(5, 20, 300),
  water(250, 1000, 6000);

  const GoalField(this.step, this.min, this.max);

  final int step;
  final int min;
  final int max;
}

class OnboardingState {
  const OnboardingState({
    this.step = 0,
    this.gender,
    this.birthDate,
    this.heightCm = 170,
    this.weightKg = 70,
    this.goal,
    this.level,
    this.workoutDays = 3,
    this.goals,
    this.isSaving = false,
  });

  static const totalSteps = 6;
  static const summaryStep = totalSteps - 1;

  final int step;
  final Gender? gender;
  final DateTime? birthDate;
  final double heightCm;
  final double weightKg;
  final FitnessGoal? goal;
  final FitnessLevel? level;
  final int workoutDays;

  /// Özet adımına geçerken hesaplanır, kullanıcı düzenleyebilir.
  final NutritionGoals? goals;
  final bool isSaving;

  bool get isSummary => step == summaryStep;

  bool get canContinue => switch (step) {
    0 => gender != null,
    1 => birthDate != null,
    2 => true,
    3 => goal != null,
    4 => level != null,
    _ => goals != null,
  };

  /// Seçimlere göre önerilen (düzenlenmemiş) hedefler.
  NutritionGoals? get recommendedGoals {
    if (gender == null || birthDate == null || goal == null) return null;
    return FitnessCalculator.calculateGoals(
      gender: gender!,
      birthDate: birthDate!,
      heightCm: heightCm,
      weightKg: weightKg,
      goal: goal!,
      workoutDaysPerWeek: workoutDays,
    );
  }

  OnboardingState copyWith({
    int? step,
    Gender? gender,
    DateTime? birthDate,
    double? heightCm,
    double? weightKg,
    FitnessGoal? goal,
    FitnessLevel? level,
    int? workoutDays,
    NutritionGoals? goals,
    bool? isSaving,
  }) {
    return OnboardingState(
      step: step ?? this.step,
      gender: gender ?? this.gender,
      birthDate: birthDate ?? this.birthDate,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      goal: goal ?? this.goal,
      level: level ?? this.level,
      workoutDays: workoutDays ?? this.workoutDays,
      goals: goals ?? this.goals,
      isSaving: isSaving ?? this.isSaving,
    );
  }
}

final onboardingControllerProvider =
    NotifierProvider.autoDispose<OnboardingController, OnboardingState>(
      OnboardingController.new,
    );

class OnboardingController extends Notifier<OnboardingState> {
  @override
  OnboardingState build() => const OnboardingState();

  void selectGender(Gender value) => state = state.copyWith(gender: value);
  void setBirthDate(DateTime value) => state = state.copyWith(birthDate: value);
  void setHeight(double value) => state = state.copyWith(heightCm: value);
  void setWeight(double value) => state = state.copyWith(weightKg: value);
  void selectGoal(FitnessGoal value) => state = state.copyWith(goal: value);
  void selectLevel(FitnessLevel value) => state = state.copyWith(level: value);
  void setWorkoutDays(int value) => state = state.copyWith(workoutDays: value);

  void next() {
    if (!state.canContinue || state.isSummary) return;
    final nextStep = state.step + 1;
    // Özet adımına girerken (girdiler değişmiş olabilir) hedefleri yeniden hesapla.
    state = nextStep == OnboardingState.summaryStep
        ? state.copyWith(step: nextStep, goals: state.recommendedGoals)
        : state.copyWith(step: nextStep);
  }

  void back() {
    if (state.step == 0 || state.isSaving) return;
    state = state.copyWith(step: state.step - 1);
  }

  /// Özetteki bir hedefi [direction] (+1 / -1) yönünde bir adım değiştirir.
  void adjustGoal(GoalField field, int direction) {
    final g = state.goals;
    if (g == null) return;
    int clamp(int v) => math.min(field.max, math.max(field.min, v));
    final delta = field.step * direction;
    state = state.copyWith(
      goals: switch (field) {
        GoalField.calories => g.copyWith(calories: clamp(g.calories + delta)),
        GoalField.protein => g.copyWith(proteinG: clamp(g.proteinG + delta)),
        GoalField.carb => g.copyWith(carbG: clamp(g.carbG + delta)),
        GoalField.fat => g.copyWith(fatG: clamp(g.fatG + delta)),
        GoalField.water => g.copyWith(waterMl: clamp(g.waterMl + delta)),
      },
    );
  }

  void resetGoals() => state = state.copyWith(goals: state.recommendedGoals);

  /// Profili kaydeder, onboarding'i tamamlar ve ilk kiloyu weight_logs'a ekler.
  Future<void> save() async {
    final s = state;
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) throw const NotSignedInException();
    if (s.gender == null ||
        s.birthDate == null ||
        s.goal == null ||
        s.level == null ||
        s.goals == null) {
      throw StateError('Onboarding bilgileri eksik.');
    }

    state = s.copyWith(isSaving: true);
    try {
      await ref
          .read(profileRepositoryProvider)
          .saveOnboarding(
            userId,
            OnboardingProfileData(
              gender: s.gender!,
              birthDate: s.birthDate!,
              heightCm: s.heightCm,
              weightKg: s.weightKg,
              goal: s.goal!,
              level: s.level!,
              weeklyWorkoutGoal: s.workoutDays,
              nutritionGoals: s.goals!,
            ),
          );
      await ref.read(weightRepositoryProvider).addWeight(userId, s.weightKg);
      ref.invalidate(currentProfileProvider);
    } finally {
      if (ref.mounted) state = state.copyWith(isSaving: false);
    }
  }
}
