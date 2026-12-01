import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Teknik hataları kullanıcıya gösterilecek Türkçe mesajlara çevirir.
String friendlyErrorMessage(Object error) {
  if (error is SocketException ||
      error is TimeoutException ||
      error is AuthRetryableFetchException ||
      error.toString().contains('ClientException')) {
    return 'İnternet bağlantını kontrol edip tekrar dene.';
  }
  if (error is StateError && error.message.contains('Supabase')) {
    return 'Uygulama yapılandırması eksik (.env).';
  }
  if (error is PostgrestException) {
    if (error.code == '42501' || error.code == 'PGRST301') {
      return 'Bu işlem için yetkin yok. Lütfen tekrar giriş yap.';
    }
    return 'Veriler alınırken bir sorun oluştu.';
  }
  if (error is AuthException) {
    return 'Oturumun sona ermiş olabilir. Lütfen tekrar giriş yap.';
  }
  return 'Bir şeyler ters gitti. Lütfen tekrar dene.';
}
