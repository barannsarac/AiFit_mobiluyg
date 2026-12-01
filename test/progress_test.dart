import 'package:flutter_test/flutter_test.dart';

import 'package:aifit/features/progress/application/progress_providers.dart';
import 'package:aifit/features/progress/data/models/weight_log.dart';

WeightLog _log(DateTime at, double kg) =>
    WeightLog(userId: 'u', weightKg: kg, loggedAt: at);

void main() {
  final now = DateTime(2026, 11, 22, 15); // Pazar

  test('dönem aralıkları (yerel saat)', () {
    final week = ProgressPeriod.week.range(now: now);
    expect(week.start, DateTime(2026, 11, 16));
    expect(week.end, DateTime(2026, 11, 23));

    final month = ProgressPeriod.month.range(now: now);
    expect(month.start, DateTime(2026, 10, 24));

    final year = ProgressPeriod.year.range(now: now);
    expect(year.start, DateTime(2025, 12));
    expect(year.end, DateTime(2026, 12));
  });

  test('hafta: günün son kaydı alınır, dönem dışı elenir, değişim', () {
    final data = WeightChartData.fromLogs(ProgressPeriod.week, [
      _log(DateTime(2026, 11, 10, 9), 90), // dönem dışı
      _log(DateTime(2026, 11, 16, 8), 80.0),
      _log(DateTime(2026, 11, 16, 20), 79.6), // aynı günün son kaydı
      _log(DateTime(2026, 11, 22, 7), 78.4),
    ], now: now);
    expect(data.points.length, 2);
    expect(data.points.first.index, 0);
    expect(data.points.first.weightKg, 79.6);
    expect(data.points.last.index, 6);
    expect(data.change, closeTo(-1.2, 1e-9));
    expect(data.dateAt(6), DateTime(2026, 11, 22));
  });

  test('yıl: aylık ortalama', () {
    final data = WeightChartData.fromLogs(ProgressPeriod.year, [
      _log(DateTime(2026, 11, 1), 80),
      _log(DateTime(2026, 11, 20), 78),
      _log(DateTime(2025, 12, 5), 85),
    ], now: now);
    expect(data.points.map((p) => p.index), [0, 11]);
    expect(data.points.last.weightKg, 79);
    expect(data.dateAt(0), DateTime(2025, 12));
  });

  test('tek kayıt: değişim yok; kayıt yok: boş', () {
    final one = WeightChartData.fromLogs(ProgressPeriod.week, [
      _log(DateTime(2026, 11, 22, 7), 78.4),
    ], now: now);
    expect(one.points.length, 1);
    expect(one.change, isNull);

    final none = WeightChartData.fromLogs(
      ProgressPeriod.month,
      const [],
      now: now,
    );
    expect(none.isEmpty, isTrue);
  });
}
