/// `exercises` tablosu satırı (egzersiz kütüphanesi).
class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.muscleGroup,
    this.equipment,
    this.description,
    this.imageUrl,
  });

  final String id;
  final String name;

  /// Göğüs, Sırt, Omuz, Biceps, Triceps, Bacak, Karın, Tüm Vücut
  final String muscleGroup;
  final String? equipment;
  final String? description;
  final String? imageUrl;

  factory Exercise.fromJson(Map<String, dynamic> json) => Exercise(
    id: json['id'] as String,
    name: json['name'] as String,
    muscleGroup: json['muscle_group'] as String? ?? '',
    equipment: json['equipment'] as String?,
    description: json['description'] as String?,
    imageUrl: json['image_url'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'muscle_group': muscleGroup,
    'equipment': equipment,
    'description': description,
    'image_url': imageUrl,
  };

  @override
  bool operator ==(Object other) => other is Exercise && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
