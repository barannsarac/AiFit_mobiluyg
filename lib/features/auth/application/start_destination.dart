import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/supabase/supabase_config.dart';
import '../../profile/data/profile_repository.dart';

/// Uygulama açılışında / girişten sonra nereye gidileceğine karar verir:
/// - Oturum yok → Giriş
/// - Oturum var, onboarding tamamlanmamış (veya profil yok) → Onboarding
/// - Oturum var, onboarding tamam → Ana Sayfa
Future<String> resolveStartDestination(WidgetRef ref) async {
  if (!SupabaseConfig.isInitialized) return AppRoutes.login;

  final user = SupabaseConfig.client.auth.currentUser;
  if (user == null) return AppRoutes.login;

  try {
    // Profil doğrudan oturumdaki kullanıcı id'siyle okunur; giriş olayı
    // provider'lara henüz ulaşmamış olsa bile doğru sonuç verir.
    final profile = await ref
        .read(profileRepositoryProvider)
        .fetchProfile(user.id);
    if (profile == null || !profile.onboardingCompleted) {
      return AppRoutes.onboarding;
    }
    return AppRoutes.home;
  } catch (e) {
    // Ağ hatası vb.: Ana Sayfa'ya git; orada "Tekrar dene" gösterilir.
    debugPrint('[AIfit] Profil okunamadı: $e');
    return AppRoutes.home;
  }
}
