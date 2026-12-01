import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../../core/utils/turkish_sort.dart';
import 'models/exercise.dart';

final exerciseRepositoryProvider = Provider<ExerciseRepository>(
  (ref) => ExerciseRepository(ref.watch(supabaseClientProvider)),
);

/// Egzersiz kütüphanesi (giriş yapmış herkes okuyabilir; değişmez,
/// bu yüzden autoDispose değil — bir kez yüklenip önbellekte kalır).
final exerciseLibraryProvider = FutureProvider<List<Exercise>>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(exerciseRepositoryProvider).fetchAll();
});

class ExerciseRepository {
  ExerciseRepository(this._client);

  final SupabaseClient _client;

  /// Kas grubuna, sonra ada göre — Türk alfabesiyle (istemcide) sıralı.
  Future<List<Exercise>> fetchAll() async {
    final rows = await _client.from('exercises').select();
    return rows.map(Exercise.fromJson).toList()..sort((a, b) {
      final byGroup = compareTurkish(a.muscleGroup, b.muscleGroup);
      return byGroup != 0 ? byGroup : compareTurkish(a.name, b.name);
    });
  }
}
