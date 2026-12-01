import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:aifit/core/notifications/notification_settings.dart';

void main() {
  test('su hatırlatma saatleri: 09:00-22:00, 2 saatte bir', () {
    const s = NotificationSettings();
    expect(s.waterSlots.map((t) => t.hour), [9, 11, 13, 15, 17, 19, 21]);
  });

  test('bitiş saati dahil edilir; 3 saat aralık', () {
    const s = NotificationSettings(
      waterIntervalHours: 3,
      waterStart: TimeOfDay(hour: 9, minute: 0),
      waterEnd: TimeOfDay(hour: 21, minute: 0),
    );
    expect(s.waterSlots.map((t) => t.hour), [9, 12, 15, 18, 21]);
  });

  test('bitiş başlangıçtan önceyse hatırlatma yok', () {
    const s = NotificationSettings(
      waterStart: TimeOfDay(hour: 22, minute: 0),
      waterEnd: TimeOfDay(hour: 9, minute: 0),
    );
    expect(s.waterSlots, isEmpty);
  });
}
