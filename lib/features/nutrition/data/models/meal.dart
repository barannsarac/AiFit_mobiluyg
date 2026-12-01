/// Öğün türü. Veritabanında İngilizce kod, arayüzde Türkçe etiket.
enum MealType {
  breakfast('breakfast', 'Kahvaltı'),
  lunch('lunch', 'Öğle Yemeği'),
  dinner('dinner', 'Akşam Yemeği'),
  snack('snack', 'Ara Öğün');

  const MealType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static MealType? fromDb(String? value) =>
      values.where((e) => e.dbValue == value).firstOrNull;
}

/// `meals` tablosu satırı.
class Meal {
  const Meal({
    this.id,
    required this.userId,
    required this.name,
    this.mealType,
    required this.calories,
    this.proteinG = 0,
    this.carbG = 0,
    this.fatG = 0,
    this.amountG,
    required this.eatenAt,
  });

  final String? id;
  final String userId;
  final String name;

  /// İsteğe bağlı (basit makro girişlerinde boş).
  final MealType? mealType;
  final int calories;
  final double proteinG;
  final double carbG;
  final double fatG;
  final double? amountG;

  /// Yerel saate çevrilmiş yeme zamanı.
  final DateTime eatenAt;

  factory Meal.fromJson(Map<String, dynamic> json) => Meal(
    id: json['id'] as String?,
    userId: json['user_id'] as String,
    name: json['name'] as String,
    mealType: MealType.fromDb(json['meal_type'] as String?),
    calories: (json['calories'] as num?)?.toInt() ?? 0,
    proteinG: (json['protein_g'] as num?)?.toDouble() ?? 0,
    carbG: (json['carb_g'] as num?)?.toDouble() ?? 0,
    fatG: (json['fat_g'] as num?)?.toDouble() ?? 0,
    amountG: (json['amount_g'] as num?)?.toDouble(),
    eatenAt: DateTime.parse(json['eaten_at'] as String).toLocal(),
  );

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'user_id': userId,
    'name': name,
    'meal_type': mealType?.dbValue,
    'calories': calories,
    'protein_g': proteinG,
    'carb_g': carbG,
    'fat_g': fatG,
    'amount_g': amountG,
    'eaten_at': eatenAt.toUtc().toIso8601String(),
  };
}
