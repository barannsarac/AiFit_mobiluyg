import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../../core/utils/error_messages.dart';

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => AccountRepository(ref.watch(supabaseClientProvider)),
);

class AccountDeletionException implements Exception {
  const AccountDeletionException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AccountRepository {
  AccountRepository(this._client);

  final SupabaseClient _client;

  /// Hesabı kalıcı olarak siler (`delete-account` Edge Function).
  /// Silme yetkisi (service role) yalnızca sunucudadır.
  Future<void> deleteAccount() async {
    try {
      await _client.functions.invoke('delete-account');
    } on FunctionException catch (e) {
      final details = e.details;
      final message = details is Map ? details['error'] : null;
      throw AccountDeletionException(
        message is String && message.isNotEmpty
            ? message
            : 'Hesap silinemedi. Lütfen biraz sonra tekrar dene.',
      );
    } catch (e) {
      throw AccountDeletionException(friendlyErrorMessage(e));
    }
    // Sunucuda kullanıcı silindi; yerel oturumu da temizle.
    try {
      await _client.auth.signOut(scope: SignOutScope.local);
    } catch (_) {}
  }
}
