import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:material_ui/material_ui.dart' show TimeOfDay;
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../utils/formatters.dart';
import 'notification_settings.dart';

/// Yerel bildirimler: su ve antrenman hatırlatıcıları.
class NotificationService {
  NotificationService._();

  static final instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  // Bildirim kimlikleri
  static const _waterDailyBase = 100; // her gün tekrarlanan (yarından itibaren)
  static const _waterTodayBase = 200; // bugün, kalan miktarla tek seferlik
  static const _workoutId = 300;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'aifit_reminders',
      'Hatırlatıcılar',
      channelDescription: 'Su ve antrenman hatırlatıcıları',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
  );

  /// Kesin saat izni istememek için yaklaşık zamanlama (birkaç dakika
  /// sapabilir; hatırlatıcı için yeterli).
  static const _mode = AndroidScheduleMode.inexactAllowWhileIdle;

  static const _dailyWaterMessages = [
    'Su içme zamanı! 💧 Bir bardak su ile güne devam et.',
    'Vücudun suya ihtiyaç duyuyor 💧 Hedefine bir adım daha yaklaş.',
    'Küçük bir mola, büyük fark: bir bardak su iç! 💦',
    'Performansın için su şart 💪💧 Şişeni doldurmayı unutma.',
  ];

  Future<void> init() async {
    if (_ready) return;
    try {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('[AIfit] Bildirimler başlatılamadı: $e');
    }
  }

  /// Android 13+ bildirim izni. Verildiyse (ya da gerekmiyorsa) true.
  Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.requestNotificationsPermission() ?? true;
  }

  Future<void> cancelAll() async {
    if (_ready) await _plugin.cancelAll();
  }

  /// Ayarlara göre tüm hatırlatıcıları yeniden kurar.
  /// [waterRemainingMl] verilirse bugünkü su bildirimleri kalan miktarı
  /// içerir; hedefe ulaşıldıysa bugün için su hatırlatması gönderilmez.
  Future<void> apply(
    NotificationSettings s, {
    int? waterRemainingMl,
    int? waterGoalMl,
  }) async {
    if (!_ready) return;
    await _plugin.cancelAll();
    if (s.waterEnabled) {
      await _scheduleWater(s, waterRemainingMl, waterGoalMl);
    }
    if (s.workoutEnabled) {
      await _plugin.zonedSchedule(
        id: _workoutId,
        title: 'Antrenman zamanı! 💪',
        body:
            'Bugünkü antrenmanın seni bekliyor. Küçük adımlar, büyük '
            'sonuçlar!',
        scheduledDate: _nextInstance(s.workoutTime),
        notificationDetails: _details,
        androidScheduleMode: _mode,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  Future<void> _scheduleWater(
    NotificationSettings s,
    int? remainingMl,
    int? goalMl,
  ) async {
    final slots = s.waterSlots;
    final now = tz.TZDateTime.now(tz.local);
    for (var i = 0; i < slots.length; i++) {
      final slot = slots[i];

      // Yarından itibaren her gün tekrarlanan genel hatırlatma.
      await _plugin.zonedSchedule(
        id: _waterDailyBase + i,
        title: 'Su içme zamanı! 💧',
        body: _dailyWaterMessages[i % _dailyWaterMessages.length],
        scheduledDate: _at(slot, now.add(const Duration(days: 1))),
        notificationDetails: _details,
        androidScheduleMode: _mode,
        matchDateTimeComponents: DateTimeComponents.time,
      );

      // Bugünün kalan saatleri: güncel kalan miktarla.
      final today = _at(slot, now);
      if (today.isAfter(now) && (remainingMl == null || remainingMl > 0)) {
        await _plugin.zonedSchedule(
          id: _waterTodayBase + i,
          title: 'Su içme zamanı! 💧',
          body: remainingMl == null
              ? 'Bir bardak su iç, vücudun teşekkür edecek!'
              : 'Hedefine ${Fmt.litersFromMl(remainingMl)} L kaldı. '
                    'Bir bardak su iç!',
          scheduledDate: today,
          notificationDetails: _details,
          androidScheduleMode: _mode,
        );
      }
    }
  }

  tz.TZDateTime _at(TimeOfDay t, tz.TZDateTime day) =>
      tz.TZDateTime(tz.local, day.year, day.month, day.day, t.hour, t.minute);

  tz.TZDateTime _nextInstance(TimeOfDay t) {
    final now = tz.TZDateTime.now(tz.local);
    var at = _at(t, now);
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
    return at;
  }
}
