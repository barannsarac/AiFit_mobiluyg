import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/home/application/home_providers.dart';
import '../../features/profile/data/profile_repository.dart';
import 'notification_service.dart';
import 'notification_settings.dart';

final notificationSettingsProvider =
    AsyncNotifierProvider<NotificationSettingsNotifier, NotificationSettings>(
      NotificationSettingsNotifier.new,
    );

class NotificationSettingsNotifier extends AsyncNotifier<NotificationSettings> {
  @override
  Future<NotificationSettings> build() => NotificationSettings.load();

  /// Kaydeder ve hatırlatıcıları yeniden kurar.
  Future<void> save(NotificationSettings settings) async {
    await settings.save();
    state = AsyncData(settings);
    await ref.read(reminderSyncProvider).sync();
  }
}

final reminderSyncProvider = Provider<ReminderSync>(ReminderSync.new);

/// Hatırlatıcıları güncel ayar ve bugünkü su verisiyle yeniden kurar.
/// Su eklendiğinde / hedef değiştiğinde çağrılır.
class ReminderSync {
  ReminderSync(this._ref);

  final Ref _ref;

  Future<void> sync() async {
    final settings = await _ref.read(notificationSettingsProvider.future);
    int? remaining;
    int? goal;
    if (settings.waterEnabled) {
      final water = _ref.read(todayWaterProvider).value;
      goal = _ref.read(currentProfileProvider).value?.waterGoalMl;
      if (water != null && goal != null) {
        remaining = math.max(0, goal - water);
      }
    }
    await NotificationService.instance.apply(
      settings,
      waterRemainingMl: remaining,
      waterGoalMl: goal,
    );
  }
}
