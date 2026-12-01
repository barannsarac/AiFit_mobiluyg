import 'package:material_ui/material_ui.dart';

/// Veritabanındaki `gender` değerleri.
enum Gender {
  male('male', 'Erkek', Icons.male_rounded),
  female('female', 'Kadın', Icons.female_rounded),
  other('other', 'Belirtmek istemiyorum', Icons.person_outline_rounded);

  const Gender(this.dbValue, this.label, this.icon);

  final String dbValue;
  final String label;
  final IconData icon;

  static Gender? fromDb(String? value) =>
      values.where((e) => e.dbValue == value).firstOrNull;
}

/// Veritabanındaki `goal` (ve program `category`) değerleri.
enum FitnessGoal {
  muscleGain(
    'muscle_gain',
    'Kas Kazanımı',
    'Kas kütleni artır, daha güçlü ol.',
    Icons.fitness_center_rounded,
  ),
  fatLoss(
    'fat_loss',
    'Yağ Yakma',
    'Yağ oranını düşür, daha fit görün.',
    Icons.local_fire_department_rounded,
  ),
  general(
    'general',
    'Formda Kalma',
    'Sağlıklı kal, kondisyonunu koru.',
    Icons.favorite_rounded,
  );

  const FitnessGoal(this.dbValue, this.label, this.description, this.icon);

  final String dbValue;
  final String label;
  final String description;
  final IconData icon;

  static FitnessGoal? fromDb(String? value) =>
      values.where((e) => e.dbValue == value).firstOrNull;
}

/// Veritabanındaki `level` değerleri.
enum FitnessLevel {
  beginner(
    'beginner',
    'Başlangıç',
    'Düzenli antrenmana yeni başlıyorum.',
    Icons.signal_cellular_alt_1_bar_rounded,
  ),
  intermediate(
    'intermediate',
    'Orta',
    '6 aydan uzun süredir antrenman yapıyorum.',
    Icons.signal_cellular_alt_2_bar_rounded,
  ),
  advanced(
    'advanced',
    'İleri',
    'Yıllardır düzenli ve yoğun çalışıyorum.',
    Icons.signal_cellular_alt_rounded,
  );

  const FitnessLevel(this.dbValue, this.label, this.description, this.icon);

  final String dbValue;
  final String label;
  final String description;
  final IconData icon;

  static FitnessLevel? fromDb(String? value) =>
      values.where((e) => e.dbValue == value).firstOrNull;
}
