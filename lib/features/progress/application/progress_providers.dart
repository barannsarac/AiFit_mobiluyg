import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../../core/utils/date_ranges.dart';
import '../../home/application/home_providers.dart';
import '../../profile/data/profile_repository.dart';
import '../../workouts/data/workout_repository.dart';
import '../data/models/weight_log.dart';
import '../data/weight_repository.dart';

/// İlerleme dönemi (yerel saate göre).
enum ProgressPeriod {
  week('Hafta'),
  month('Ay'),
  year('Yıl');

  const ProgressPeriod(this.label);
  final String label;

  /// Hafta: bugün dahil son 7 gün; Ay: son 30 gün; Yıl: bu ay dahil son 12 ay.
  DateRange range({DateTime? now}) {
    final n = (now ?? DateTime.now()).toLocal();
    final tomorrow = DateTime(n.year, n.month, n.day + 1);
    return switch (this) {
      ProgressPeriod.week => DateRange(
        DateTime(n.year, n.month, n.day - 6),
        tomorrow,
      ),
      ProgressPeriod.month => DateRange(
        DateTime(n.year, n.month, n.day - 29),
        tomorrow,
      ),
      ProgressPeriod.year => DateRange(
        DateTime(n.year, n.month - 11),
        DateTime(n.year, n.month + 1),
      ),
    };
  }

  /// Grafikteki x ekseni kaç adım (gün ya da ay).
  int get buckets => switch (this) {
    ProgressPeriod.week => 7,
    ProgressPeriod.month => 30,
    ProgressPeriod.year => 12,
  };
}

/// Grafikte bir nokta: [index] dönem başından itibaren gün/ay sırası.
typedef WeightPoint = ({int index, double weightKg});

class WeightChartData {
  const WeightChartData({
    required this.period,
    required this.start,
    required this.points,
  });

  final ProgressPeriod period;

  /// Dönemin ilk günü / ayı (x = 0).
  final DateTime start;
  final List<WeightPoint> points;

  bool get isEmpty => points.isEmpty;

  /// Dönem içindeki değişim (son − ilk); tek nokta varsa null.
  double? get change =>
      points.length < 2 ? null : points.last.weightKg - points.first.weightKg;

  /// x sırasına karşılık gelen tarih.
  DateTime dateAt(int index) => period == ProgressPeriod.year
      ? DateTime(start.year, start.month + index)
      : DateTime(start.year, start.month, start.day + index);

  /// Kayıtları noktalara çevirir. Hafta/Ay: her günün SON kaydı.
  /// Yıl: her ayın ortalaması.
  static WeightChartData fromLogs(
    ProgressPeriod period,
    List<WeightLog> logs, {
    DateTime? now,
  }) {
    final range = period.range(now: now);
    final start = range.start;
    final byBucket = <int, List<double>>{};
    for (final log in logs) {
      final t = log.loggedAt.toLocal();
      final index = period == ProgressPeriod.year
          ? (t.year - start.year) * 12 + (t.month - start.month)
          : DateTime(t.year, t.month, t.day).difference(start).inHours ~/
                24; // DST'ye dayanıklı
      if (index < 0 || index >= period.buckets) continue;
      byBucket.putIfAbsent(index, () => []).add(log.weightKg);
    }
    final indices = byBucket.keys.toList()..sort();
    final points = [
      for (final i in indices)
        (
          index: i,
          weightKg: period == ProgressPeriod.year
              ? byBucket[i]!.reduce((a, b) => a + b) / byBucket[i]!.length
              // logs eskiden yeniye sıralı geldiği için son eleman günün son kaydı
              : byBucket[i]!.last,
        ),
    ];
    return WeightChartData(period: period, start: start, points: points);
  }
}

class ProgressStats {
  const ProgressStats({
    required this.workouts,
    required this.totalMinutes,
    required this.calories,
  });

  final int workouts;
  final int totalMinutes;
  final int calories;
}

/// Seçili dönem (Hafta / Ay / Yıl).
final selectedProgressPeriodProvider =
    NotifierProvider<SelectedProgressPeriod, ProgressPeriod>(
      SelectedProgressPeriod.new,
    );

class SelectedProgressPeriod extends Notifier<ProgressPeriod> {
  @override
  ProgressPeriod build() => ProgressPeriod.week;

  void select(ProgressPeriod period) => state = period;
}

final weightChartProvider = FutureProvider.autoDispose<WeightChartData>((
  ref,
) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) throw const NotSignedInException();
  final period = ref.watch(selectedProgressPeriodProvider);
  final logs = await ref
      .watch(weightRepositoryProvider)
      .fetchLogs(userId, period.range());
  return WeightChartData.fromLogs(period, logs);
});

final progressStatsProvider = FutureProvider.autoDispose<ProgressStats>((
  ref,
) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) throw const NotSignedInException();
  final period = ref.watch(selectedProgressPeriodProvider);
  final workouts = await ref
      .watch(workoutRepositoryProvider)
      .fetchFinishedWorkouts(userId, period.range());
  return ProgressStats(
    workouts: workouts.length,
    totalMinutes: workouts.fold(0, (s, w) => s + (w.durationMin ?? 0)),
    calories: workouts.fold(0, (s, w) => s + (w.caloriesBurned ?? 0)),
  );
});

/// En son kilo kaydı (dönemden bağımsız).
final latestWeightProvider = FutureProvider.autoDispose<WeightLog?>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) throw const NotSignedInException();
  return ref.watch(weightRepositoryProvider).fetchLatest(userId);
});

final progressActionsProvider = Provider<ProgressActions>(ProgressActions.new);

/// Kilo / boy yazma işlemleri; ardından bu ekran ve Ana Sayfa yenilenir.
class ProgressActions {
  ProgressActions(this._ref);

  final Ref _ref;

  static const minWeight = 30.0;
  static const maxWeight = 300.0;
  static const minHeight = 100;
  static const maxHeight = 250;

  String get _userId {
    final id = _ref.read(currentUserIdProvider);
    if (id == null) throw const NotSignedInException();
    return id;
  }

  Future<void> saveWeight(DateTime day, double weightKg) async {
    final userId = _userId;
    await _ref.read(weightRepositoryProvider).saveForDay(userId, day, weightKg);
    // Bugünün kaydıysa profildeki güncel kilo da güncellenir.
    if (DateRange.today().contains(day)) {
      await _ref.read(profileRepositoryProvider).updateWeight(userId, weightKg);
      _ref.invalidate(currentProfileProvider);
    }
    _ref.invalidate(weightChartProvider);
    _ref.invalidate(latestWeightProvider);
    _ref.invalidate(homeDashboardProvider);
  }

  Future<void> saveHeight(int heightCm) async {
    await _ref.read(profileRepositoryProvider).updateHeight(_userId, heightCm);
    _ref.invalidate(currentProfileProvider);
  }
}
