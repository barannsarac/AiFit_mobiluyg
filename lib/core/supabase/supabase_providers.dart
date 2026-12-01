import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_config.dart';

/// Supabase istemcisi. `.env` boşsa anlaşılır bir hata fırlatır.
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  if (!SupabaseConfig.isInitialized) {
    throw StateError(
      'Supabase yapılandırılmamış. .env dosyasındaki SUPABASE_URL ve '
      'SUPABASE_ANON_KEY değerlerini kontrol et.',
    );
  }
  return SupabaseConfig.client;
});

/// Şu anki kullanıcı (oturum yoksa null).
///
/// Oturum olaylarını doğrudan dinler (StreamProvider yerine); böylece
/// Riverpod dinlenmeyen provider'ları duraklatsa bile giriş/çıkış anında
/// değer güncel kalır.
final currentUserProvider = NotifierProvider<CurrentUserNotifier, User?>(
  CurrentUserNotifier.new,
);

class CurrentUserNotifier extends Notifier<User?> {
  @override
  User? build() {
    if (!SupabaseConfig.isInitialized) return null;
    final auth = SupabaseConfig.client.auth;
    final sub = auth.onAuthStateChange.listen((_) => state = auth.currentUser);
    ref.onDispose(sub.cancel);
    return auth.currentUser;
  }
}

/// Kullanıcı id'si. Veri provider'ları bunu izler; böylece çıkış / farklı
/// kullanıcıyla giriş yapıldığında tüm veriler otomatik yenilenir.
/// (Token yenilemede id değişmediği için gereksiz yeniden yükleme olmaz.)
final currentUserIdProvider = Provider<String?>((ref) {
  return ref.watch(currentUserProvider)?.id;
});

/// Oturum gerektiren bir provider oturum yokken çalıştırılırsa fırlatılır.
class NotSignedInException implements Exception {
  const NotSignedInException();

  @override
  String toString() => 'Oturum açılmamış.';
}
