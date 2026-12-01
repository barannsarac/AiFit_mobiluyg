/// `weight_logs` tablosu satırı.
class WeightLog {
  const WeightLog({
    this.id,
    required this.userId,
    required this.weightKg,
    required this.loggedAt,
  });

  final String? id;
  final String userId;
  final double weightKg;
  final DateTime loggedAt;

  factory WeightLog.fromJson(Map<String, dynamic> json) => WeightLog(
    id: json['id'] as String?,
    userId: json['user_id'] as String,
    weightKg: (json['weight_kg'] as num).toDouble(),
    loggedAt: DateTime.parse(json['logged_at'] as String).toLocal(),
  );

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'user_id': userId,
    'weight_kg': weightKg,
    'logged_at': loggedAt.toUtc().toIso8601String(),
  };
}
