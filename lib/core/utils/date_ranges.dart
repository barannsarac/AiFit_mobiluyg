/// Kullanıcının YEREL saatine göre [start, end) aralığı.
/// Veritabanına gönderirken UTC ISO-8601'e çevrilir; böylece "bugün",
/// telefonun saat dilimine göre gece yarısından gece yarısına hesaplanır.
class DateRange {
  const DateRange(this.start, this.end);

  final DateTime start;
  final DateTime end;

  String get startUtcIso => start.toUtc().toIso8601String();
  String get endUtcIso => end.toUtc().toIso8601String();

  bool contains(DateTime t) {
    final local = t.toLocal();
    return !local.isBefore(start) && local.isBefore(end);
  }

  /// Verilen günün (yerel) 00:00 - ertesi gün 00:00 aralığı.
  static DateRange day(DateTime date) {
    final d = date.toLocal();
    return DateRange(
      DateTime(d.year, d.month, d.day),
      DateTime(d.year, d.month, d.day + 1),
    );
  }

  static DateRange today({DateTime? now}) => day(now ?? DateTime.now());

  /// Pazartesi 00:00 - sonraki Pazartesi 00:00 (yerel).
  static DateRange thisWeek({DateTime? now}) {
    final n = (now ?? DateTime.now()).toLocal();
    final start = DateTime(
      n.year,
      n.month,
      n.day - (n.weekday - DateTime.monday),
    );
    return DateRange(start, DateTime(start.year, start.month, start.day + 7));
  }
}
