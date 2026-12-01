import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../../core/utils/date_ranges.dart';
import 'models/weight_log.dart';

final weightRepositoryProvider = Provider<WeightRepository>(
  (ref) => WeightRepository(ref.watch(supabaseClientProvider)),
);

class WeightRepository {
  WeightRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'weight_logs';

  Future<WeightLog?> fetchLatest(String userId) async {
    final row = await _client
        .from(_table)
        .select()
        .eq('user_id', userId)
        .order('logged_at', ascending: false)
        .limit(1)
        .maybeSingle();
    return row == null ? null : WeightLog.fromJson(row);
  }

  Future<WeightLog> addWeight(String userId, double weightKg) async {
    final log = WeightLog(
      userId: userId,
      weightKg: weightKg,
      loggedAt: DateTime.now(),
    );
    final row = await _client
        .from(_table)
        .insert(log.toJson())
        .select()
        .single();
    return WeightLog.fromJson(row);
  }

  /// Aralıktaki kilo kayıtları (eskiden yeniye).
  Future<List<WeightLog>> fetchLogs(String userId, DateRange range) async {
    final rows = await _client
        .from(_table)
        .select()
        .eq('user_id', userId)
        .gte('logged_at', range.startUtcIso)
        .lt('logged_at', range.endUtcIso)
        .order('logged_at', ascending: true);
    return rows.map(WeightLog.fromJson).toList();
  }

  /// [day] gününe (yerel) kilo kaydeder. O gün için kayıt varsa üzerine
  /// yazar (en son kaydı günceller, aynı günün diğer kayıtlarını siler).
  Future<void> saveForDay(String userId, DateTime day, double weightKg) async {
    final existing = await fetchLogs(userId, DateRange.day(day));
    if (existing.isEmpty) {
      final now = DateTime.now();
      final isToday = DateRange.today().contains(day);
      // Geçmiş günler için öğlen saati: saat dilimi kaymalarında gün değişmez.
      final loggedAt = isToday
          ? now
          : DateTime(day.year, day.month, day.day, 12);
      await _client
          .from(_table)
          .insert(
            WeightLog(
              userId: userId,
              weightKg: weightKg,
              loggedAt: loggedAt,
            ).toJson(),
          );
      return;
    }
    final keep = existing.last;
    await _client
        .from(_table)
        .update({'weight_kg': weightKg})
        .eq('id', keep.id!);
    final extra = [
      for (final l in existing)
        if (l.id != keep.id) l.id!,
    ];
    if (extra.isNotEmpty) {
      await _client.from(_table).delete().inFilter('id', extra);
    }
  }
}
