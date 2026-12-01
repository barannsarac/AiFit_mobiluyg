import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../../core/utils/error_messages.dart';
import 'models/chat_message.dart';

final aiCoachRepositoryProvider = Provider<AiCoachRepository>(
  (ref) => AiCoachRepository(ref.watch(supabaseClientProvider)),
);

/// Kullanıcıya gösterilecek Türkçe hata.
class AiCoachException implements Exception {
  const AiCoachException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AiCoachRepository {
  AiCoachRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'chat_messages';
  static const _function = 'ai-coach';

  /// Sohbet geçmişi (eskiden yeniye).
  Future<List<ChatMessage>> fetchHistory(
    String userId, {
    int limit = 100,
  }) async {
    final rows = await _client
        .from(_table)
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(limit);
    return rows.map(ChatMessage.fromJson).toList().reversed.toList();
  }

  /// Mesajı Edge Function'a gönderir; kaydedilen kullanıcı mesajı ve
  /// AI cevabını döndürür. Hatalarda [AiCoachException] fırlatır.
  Future<({ChatMessage user, ChatMessage reply})> sendMessage(
    String text,
  ) async {
    try {
      final res = await _client.functions.invoke(
        _function,
        body: {
          'message': text,
          // "Bugün" verileri telefonun saat dilimine göre hesaplansın.
          'tz_offset_minutes': DateTime.now().timeZoneOffset.inMinutes,
        },
      );
      final data = res.data;
      final list = data is Map ? data['messages'] : null;
      if (list is! List || list.length < 2) {
        throw const AiCoachException('Cevap alınamadı. Lütfen tekrar dene.');
      }
      final messages = list
          .cast<Map<String, dynamic>>()
          .map(ChatMessage.fromJson)
          .toList();
      return (
        user: messages.firstWhere((m) => m.isUser),
        reply: messages.firstWhere((m) => !m.isUser),
      );
    } on FunctionException catch (e) {
      // Fonksiyon Türkçe { error } döndürür; onu göster.
      final details = e.details;
      final message = details is Map ? details['error'] : null;
      if (kDebugMode) {
        // Teşhis için (yalnızca debug): HTTP durumu ve sunucunun kısa kodu.
        final code = details is Map ? details['code'] : null;
        debugPrint('[ai-coach] HTTP ${e.status} code=$code');
      }
      throw AiCoachException(
        message is String && message.isNotEmpty
            ? message
            : 'AI Koç şu anda cevap veremiyor. Lütfen biraz sonra tekrar dene.',
      );
    } on AiCoachException {
      rethrow;
    } catch (e) {
      throw AiCoachException(friendlyErrorMessage(e));
    }
  }

  /// Kullanıcının tüm sohbet geçmişini siler.
  Future<void> clearHistory(String userId) async {
    await _client.from(_table).delete().eq('user_id', userId);
  }
}
