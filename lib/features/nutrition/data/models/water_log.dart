/// `water_logs` tablosu satırı.
class WaterLog {
  const WaterLog({
    this.id,
    required this.userId,
    required this.amountMl,
    required this.loggedAt,
  });

  final String? id;
  final String userId;
  final int amountMl;
  final DateTime loggedAt;

  factory WaterLog.fromJson(Map<String, dynamic> json) => WaterLog(
    id: json['id'] as String?,
    userId: json['user_id'] as String,
    amountMl: (json['amount_ml'] as num).toInt(),
    loggedAt: DateTime.parse(json['logged_at'] as String).toLocal(),
  );

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'user_id': userId,
    'amount_ml': amountMl,
    'logged_at': loggedAt.toUtc().toIso8601String(),
  };
}
