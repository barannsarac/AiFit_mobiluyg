import 'package:intl/intl.dart';

/// Türkçe sayı / tarih biçimleri (1.820 kcal, 78,4 kg, 14 Ekim 2025).
abstract final class Fmt {
  static final NumberFormat _integer = NumberFormat('#,##0', 'tr_TR');
  static final NumberFormat _oneDecimal = NumberFormat('#,##0.#', 'tr_TR');
  static final DateFormat _longDate = DateFormat('d MMMM y', 'tr_TR');

  /// 1820 -> "1.820"
  static String integer(num value) => _integer.format(value.round());

  /// 78.4 -> "78,4", 78.0 -> "78"
  static String decimal(num value) => _oneDecimal.format(value);

  /// 1500 ml -> "1,5"
  static String litersFromMl(num ml) => _oneDecimal.format(ml / 1000);

  /// 14 Ekim 2025
  static String longDate(DateTime date) => _longDate.format(date);
}
