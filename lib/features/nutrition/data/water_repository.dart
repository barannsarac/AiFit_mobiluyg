import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../../core/utils/date_ranges.dart';
import 'models/water_log.dart';

final waterRepositoryProvider = Provider<WaterRepository>(
  (ref) => WaterRepository(ref.watch(supabaseClientProvider)),
);

class WaterRepository {
  WaterRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'water_logs';

  /// Aralıktaki toplam su (ml).
  Future<int> fetchTotalMl(String userId, DateRange range) async {
    final rows = await _client
        .from(_table)
        .select('amount_ml')
        .eq('user_id', userId)
        .gte('logged_at', range.startUtcIso)
        .lt('logged_at', range.endUtcIso);
    return rows.fold<int>(0, (sum, r) => sum + (r['amount_ml'] as num).toInt());
  }

  /// Aralıktaki su kayıtları (eskiden yeniye).
  Future<List<WaterLog>> fetchLogs(String userId, DateRange range) async {
    final rows = await _client
        .from(_table)
        .select()
        .eq('user_id', userId)
        .gte('logged_at', range.startUtcIso)
        .lt('logged_at', range.endUtcIso)
        .order('logged_at', ascending: true);
    return rows.map(WaterLog.fromJson).toList();
  }

  /// [loggedAt] verilmezse şu an kullanılır.
  Future<WaterLog> addWater(
    String userId,
    int amountMl, {
    DateTime? loggedAt,
  }) async {
    final log = WaterLog(
      userId: userId,
      amountMl: amountMl,
      loggedAt: loggedAt ?? DateTime.now(),
    );
    final row = await _client
        .from(_table)
        .insert(log.toJson())
        .select()
        .single();
    return WaterLog.fromJson(row);
  }

  Future<void> deleteLog(String waterLogId) async {
    await _client.from(_table).delete().eq('id', waterLogId);
  }
}
