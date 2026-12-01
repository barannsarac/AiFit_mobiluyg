import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../../core/utils/error_messages.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(supabaseClientProvider)),
);

/// Kullanıcıya gösterilecek Türkçe mesajı taşıyan kimlik doğrulama hatası.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

enum SignUpResult {
  /// Oturum hemen açıldı (e-posta doğrulaması kapalı).
  signedIn,

  /// Doğrulama e-postası gönderildi; kullanıcı bağlantıya tıklamalı.
  confirmationRequired,
}

class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient _client;

  GoTrueClient get _auth => _client.auth;

  Future<void> signIn({required String email, required String password}) {
    return _guard(() async {
      await _auth.signInWithPassword(email: email.trim(), password: password);
    });
  }

  /// Ad soyad `full_name` metadata'sı olarak gönderilir; veritabanındaki
  /// `handle_new_user` trigger'ı bunu `profiles.full_name`'e yazar.
  Future<SignUpResult> signUp({
    required String fullName,
    required String email,
    required String password,
  }) {
    return _guard(() async {
      final res = await _auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': fullName.trim()},
      );

      // E-posta doğrulaması açıkken kayıtlı bir e-postayla kayıt olunursa
      // Supabase güvenlik gereği hata vermez; kimliği (identity) olmayan
      // sahte bir kullanıcı döner.
      final identities = res.user?.identities;
      if (res.user != null && identities != null && identities.isEmpty) {
        throw const AuthFailure('Bu e-posta zaten kayıtlı.');
      }

      if (res.session != null && res.user != null) {
        // Trigger'a ek güvence: ad soyadı profil satırına da yaz.
        await _client
            .from('profiles')
            .update({'full_name': fullName.trim()})
            .eq('id', res.user!.id);
        return SignUpResult.signedIn;
      }
      return SignUpResult.confirmationRequired;
    });
  }

  Future<void> sendPasswordReset(String email) {
    return _guard(() => _auth.resetPasswordForEmail(email.trim()));
  }

  Future<void> signOut() => _guard(() => _auth.signOut());

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthFailure {
      rethrow;
    } on AuthException catch (e) {
      throw AuthFailure(authErrorMessage(e));
    } catch (e) {
      throw AuthFailure(friendlyErrorMessage(e));
    }
  }
}

/// Supabase Auth hata kodlarını Türkçe mesajlara çevirir.
/// Kodlar: https://supabase.com/docs/guides/auth/debugging/error-codes
String authErrorMessage(AuthException e) {
  if (e is AuthRetryableFetchException) {
    return 'Sunucuya ulaşılamadı. İnternet bağlantını kontrol et.';
  }
  switch (e.code) {
    case 'invalid_credentials':
      return 'E-posta veya şifre hatalı.';
    case 'user_already_exists':
    case 'email_exists':
      return 'Bu e-posta zaten kayıtlı.';
    case 'email_not_confirmed':
      return 'E-posta adresin henüz doğrulanmamış. Gelen kutunu kontrol et.';
    case 'weak_password':
      return 'Şifre çok zayıf. En az 6 karakterli, daha güçlü bir şifre seç.';
    case 'email_address_invalid':
    case 'validation_failed':
      return 'Geçerli bir e-posta adresi gir.';
    case 'over_email_send_rate_limit':
    case 'over_request_rate_limit':
      return 'Çok fazla deneme yaptın. Lütfen biraz sonra tekrar dene.';
    case 'signup_disabled':
    case 'email_provider_disabled':
      return 'E-posta ile kayıt şu anda kapalı.';
    case 'user_not_found':
      return 'Bu e-posta ile kayıtlı bir kullanıcı bulunamadı.';
    case 'user_banned':
      return 'Bu hesap askıya alınmış.';
    case 'session_expired':
    case 'refresh_token_not_found':
      return 'Oturumun sona erdi. Lütfen tekrar giriş yap.';
  }
  // Kodsuz eski hata mesajları için yedek kontrol.
  final msg = e.message.toLowerCase();
  if (msg.contains('invalid login credentials')) {
    return 'E-posta veya şifre hatalı.';
  }
  if (msg.contains('already registered')) return 'Bu e-posta zaten kayıtlı.';
  if (msg.contains('email not confirmed')) {
    return 'E-posta adresin henüz doğrulanmamış. Gelen kutunu kontrol et.';
  }
  return 'Bir hata oluştu. Lütfen tekrar dene.';
}
