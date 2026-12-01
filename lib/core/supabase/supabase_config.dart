import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase bağlantısı. Yalnızca URL ve anon (public) anahtar kullanılır;
/// service_role anahtarı ASLA istemci koduna konmamalıdır.
abstract final class SupabaseConfig {
  static bool _initialized = false;
  static bool get isInitialized => _initialized;

  static Future<void> init() async {
    await dotenv.load(fileName: '.env');
    final url = dotenv.maybeGet('SUPABASE_URL')?.trim() ?? '';
    final anonKey = dotenv.maybeGet('SUPABASE_ANON_KEY')?.trim() ?? '';

    if (url.isEmpty || anonKey.isEmpty) {
      debugPrint(
        '[AIfit] .env içinde SUPABASE_URL / SUPABASE_ANON_KEY boş. '
        'Supabase başlatılmadı.',
      );
      return;
    }

    // Eski 'anon' JWT anahtarı da yeni 'sb_publishable_...' anahtarı da çalışır.
    await Supabase.initialize(url: url, publishableKey: anonKey);
    _initialized = true;
  }

  static SupabaseClient get client => Supabase.instance.client;
}
