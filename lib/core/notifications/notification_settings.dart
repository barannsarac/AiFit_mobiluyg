import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Hatırlatıcı ayarları (cihazda, shared_preferences'ta tutulur).
class NotificationSettings {
  const NotificationSettings({
    this.waterEnabled = false,
    this.waterIntervalHours = 2,
    this.waterStart = const TimeOfDay(hour: 9, minute: 0),
    this.waterEnd = const TimeOfDay(hour: 22, minute: 0),
    this.workoutEnabled = false,
    this.workoutTime = const TimeOfDay(hour: 18, minute: 0),
  });

  static const intervalOptions = [1, 2, 3];

  final bool waterEnabled;
  final int waterIntervalHours;
  final TimeOfDay waterStart;
  final TimeOfDay waterEnd;
  final bool workoutEnabled;
  final TimeOfDay workoutTime;

  bool get anyEnabled => waterEnabled || workoutEnabled;

  /// Başlangıç–bitiş arasında [waterIntervalHours] aralıklı saatler.
  List<TimeOfDay> get waterSlots {
    final start = waterStart.hour * 60 + waterStart.minute;
    final end = waterEnd.hour * 60 + waterEnd.minute;
    if (end < start) return const [];
    return [
      for (var m = start; m <= end; m += waterIntervalHours * 60)
        TimeOfDay(hour: m ~/ 60, minute: m % 60),
    ];
  }

  NotificationSettings copyWith({
    bool? waterEnabled,
    int? waterIntervalHours,
    TimeOfDay? waterStart,
    TimeOfDay? waterEnd,
    bool? workoutEnabled,
    TimeOfDay? workoutTime,
  }) {
    return NotificationSettings(
      waterEnabled: waterEnabled ?? this.waterEnabled,
      waterIntervalHours: waterIntervalHours ?? this.waterIntervalHours,
      waterStart: waterStart ?? this.waterStart,
      waterEnd: waterEnd ?? this.waterEnd,
      workoutEnabled: workoutEnabled ?? this.workoutEnabled,
      workoutTime: workoutTime ?? this.workoutTime,
    );
  }

  // ---- Kalıcılık ------------------------------------------------------------

  static const _kWater = 'notif.water.enabled';
  static const _kInterval = 'notif.water.interval';
  static const _kStart = 'notif.water.start';
  static const _kEnd = 'notif.water.end';
  static const _kWorkout = 'notif.workout.enabled';
  static const _kWorkoutTime = 'notif.workout.time';
  static const _allKeys = [
    _kWater,
    _kInterval,
    _kStart,
    _kEnd,
    _kWorkout,
    _kWorkoutTime,
  ];

  static int _toMinutes(TimeOfDay t) => t.hour * 60 + t.minute;
  static TimeOfDay _fromMinutes(int m) =>
      TimeOfDay(hour: (m ~/ 60) % 24, minute: m % 60);

  static Future<NotificationSettings> load() async {
    final p = await SharedPreferences.getInstance();
    const d = NotificationSettings();
    return NotificationSettings(
      waterEnabled: p.getBool(_kWater) ?? d.waterEnabled,
      waterIntervalHours: p.getInt(_kInterval) ?? d.waterIntervalHours,
      waterStart: _fromMinutes(p.getInt(_kStart) ?? _toMinutes(d.waterStart)),
      waterEnd: _fromMinutes(p.getInt(_kEnd) ?? _toMinutes(d.waterEnd)),
      workoutEnabled: p.getBool(_kWorkout) ?? d.workoutEnabled,
      workoutTime: _fromMinutes(
        p.getInt(_kWorkoutTime) ?? _toMinutes(d.workoutTime),
      ),
    );
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kWater, waterEnabled);
    await p.setInt(_kInterval, waterIntervalHours);
    await p.setInt(_kStart, _toMinutes(waterStart));
    await p.setInt(_kEnd, _toMinutes(waterEnd));
    await p.setBool(_kWorkout, workoutEnabled);
    await p.setInt(_kWorkoutTime, _toMinutes(workoutTime));
  }

  /// Çıkışta: bir sonraki kullanıcı eski ayarları devralmasın.
  static Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    for (final k in _allKeys) {
      await p.remove(k);
    }
  }
}
