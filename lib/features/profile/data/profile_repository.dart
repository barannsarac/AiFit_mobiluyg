import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/fitness_enums.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../core/utils/fitness_calculator.dart';
import 'models/onboarding_profile_data.dart';
import 'models/user_profile.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(supabaseClientProvider)),
);

/// Oturumdaki kullanıcının profili. Oturum değişince yeniden yüklenir.
final currentProfileProvider = FutureProvider<UserProfile?>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;
  return ref.watch(profileRepositoryProvider).fetchProfile(userId);
});

class ProfileRepository {
  ProfileRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'profiles';

  Future<UserProfile?> fetchProfile(String userId) async {
    final row = await _client
        .from(_table)
        .select()
        .eq('id', userId)
        .maybeSingle();
    return row == null ? null : UserProfile.fromJson(row);
  }

  Future<void> updateFullName(String userId, String fullName) async {
    await _client
        .from(_table)
        .update({'full_name': fullName.trim()})
        .eq('id', userId);
  }

  /// Kişisel Bilgiler ekranı: ad, doğum tarihi, cinsiyet, boy, kilo.
  Future<void> updatePersonalInfo(
    String userId, {
    required String fullName,
    required DateTime? birthDate,
    required Gender? gender,
    required double? heightCm,
    required double? weightKg,
  }) async {
    await _client
        .from(_table)
        .update({
          'full_name': fullName.trim(),
          'birth_date': birthDate == null
              ? null
              : DateFormat('yyyy-MM-dd').format(birthDate),
          'gender': gender?.dbValue,
          'height_cm': heightCm,
          'weight_kg': weightKg,
        })
        .eq('id', userId);
  }

  /// Hedeflerim ekranı: hedef, seviye, haftalık gün ve günlük hedefler.
  Future<void> updateGoals(
    String userId, {
    required FitnessGoal goal,
    required FitnessLevel level,
    required int weeklyWorkoutGoal,
    required NutritionGoals nutrition,
  }) async {
    await _client
        .from(_table)
        .update({
          'goal': goal.dbValue,
          'level': level.dbValue,
          'weekly_workout_goal': weeklyWorkoutGoal,
          'daily_calorie_goal': nutrition.calories,
          'protein_goal_g': nutrition.proteinG,
          'carb_goal_g': nutrition.carbG,
          'fat_goal_g': nutrition.fatG,
          'water_goal_ml': nutrition.waterMl,
        })
        .eq('id', userId);
  }

  Future<void> updateAvatarUrl(String userId, String? avatarUrl) async {
    await _client
        .from(_table)
        .update({'avatar_url': avatarUrl})
        .eq('id', userId);
  }

  Future<void> updateWeight(String userId, double weightKg) async {
    await _client.from(_table).update({'weight_kg': weightKg}).eq('id', userId);
  }

  Future<void> updateHeight(String userId, int heightCm) async {
    await _client.from(_table).update({'height_cm': heightCm}).eq('id', userId);
  }

  /// Günlük beslenme ve su hedeflerini günceller.
  Future<void> updateNutritionGoals(
    String userId, {
    required int calories,
    required int proteinG,
    required int carbG,
    required int fatG,
    required int waterMl,
  }) async {
    await _client
        .from(_table)
        .update({
          'daily_calorie_goal': calories,
          'protein_goal_g': proteinG,
          'carb_goal_g': carbG,
          'fat_goal_g': fatG,
          'water_goal_ml': waterMl,
        })
        .eq('id', userId);
  }

  /// Onboarding sonucunu kaydeder ve `onboarding_completed = true` yapar.
  /// Satır kayıt trigger'ı ile oluşturulduğu için `update` kullanılır;
  /// satır yoksa `.single()` hata fırlatır.
  Future<UserProfile> saveOnboarding(
    String userId,
    OnboardingProfileData data,
  ) async {
    final row = await _client
        .from(_table)
        .update(data.toJson())
        .eq('id', userId)
        .select()
        .single();
    return UserProfile.fromJson(row);
  }
}
