import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/notifications/notification_providers.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/notifications/notification_settings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';

String _fmtTime(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    NotificationSettings next, {
    bool needsPermission = false,
  }) async {
    if (needsPermission) {
      final granted = await NotificationService.instance.requestPermission();
      if (!granted) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Bildirim izni verilmedi. Hatırlatıcılar için telefon '
                'ayarlarından AIfit\'e bildirim izni ver.',
              ),
            ),
          );
        }
        return;
      }
    }
    await ref.read(notificationSettingsProvider.notifier).save(next);
  }

  Future<TimeOfDay?> _pickTime(BuildContext context, TimeOfDay initial) {
    return showTimePicker(
      context: context,
      initialTime: initial,
      helpText: 'Saat seç',
      cancelText: 'Vazgeç',
      confirmText: 'Seç',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(notificationSettingsProvider);
    final theme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Bildirim Ayarları')),
      body: settings.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: ErrorRetry(
              error: e,
              onRetry: () => ref.invalidate(notificationSettingsProvider),
            ),
          ),
        ),
        data: (s) => ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          children: [
            // ---- Su ----------------------------------------------------
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SwitchRow(
                    icon: Icons.water_drop_rounded,
                    iconColor: AppColors.water,
                    title: 'Su hatırlatıcısı',
                    subtitle: 'Gün içinde düzenli aralıklarla hatırlatır.',
                    value: s.waterEnabled,
                    onChanged: (v) => _save(
                      context,
                      ref,
                      s.copyWith(waterEnabled: v),
                      needsPermission: v,
                    ),
                  ),
                  if (s.waterEnabled) ...[
                    const Divider(height: AppSpacing.xl),
                    Text('Aralık', style: theme.titleSmall),
                    const SizedBox(height: AppSpacing.sm),
                    FilterChipRow(
                      padding: EdgeInsets.zero,
                      labels: [
                        for (final h in NotificationSettings.intervalOptions)
                          '$h saat',
                      ],
                      selectedIndex: NotificationSettings.intervalOptions
                          .indexOf(s.waterIntervalHours),
                      onSelected: (i) => _save(
                        context,
                        ref,
                        s.copyWith(
                          waterIntervalHours:
                              NotificationSettings.intervalOptions[i],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: _TimeTile(
                            label: 'Başlangıç',
                            time: s.waterStart,
                            onTap: () async {
                              final t = await _pickTime(context, s.waterStart);
                              if (t != null && context.mounted) {
                                await _save(
                                  context,
                                  ref,
                                  s.copyWith(waterStart: t),
                                );
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: _TimeTile(
                            label: 'Bitiş',
                            time: s.waterEnd,
                            onTap: () async {
                              final t = await _pickTime(context, s.waterEnd);
                              if (t != null && context.mounted) {
                                await _save(
                                  context,
                                  ref,
                                  s.copyWith(waterEnd: t),
                                );
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      s.waterSlots.isEmpty
                          ? 'Bitiş saati başlangıçtan sonra olmalı.'
                          : 'Hatırlatma saatleri: '
                                '${s.waterSlots.map(_fmtTime).join(', ')}',
                      style: theme.bodySmall?.copyWith(
                        color: s.waterSlots.isEmpty
                            ? AppColors.error
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            // ---- Antrenman ----------------------------------------------
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SwitchRow(
                    icon: Icons.fitness_center_rounded,
                    iconColor: AppColors.primary,
                    title: 'Antrenman hatırlatıcısı',
                    subtitle: 'Her gün seçtiğin saatte hatırlatır.',
                    value: s.workoutEnabled,
                    onChanged: (v) => _save(
                      context,
                      ref,
                      s.copyWith(workoutEnabled: v),
                      needsPermission: v,
                    ),
                  ),
                  if (s.workoutEnabled) ...[
                    const Divider(height: AppSpacing.xl),
                    _TimeTile(
                      label: 'Saat',
                      time: s.workoutTime,
                      onTap: () async {
                        final t = await _pickTime(context, s.workoutTime);
                        if (t != null && context.mounted) {
                          await _save(context, ref, s.copyWith(workoutTime: t));
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Hatırlatıcılar bu cihaza kaydedilir. Pil tasarrufu nedeniyle '
              'birkaç dakika gecikebilir.',
              style: theme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Row(
      children: [
        Icon(icon, color: iconColor),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.titleSmall),
              Text(subtitle, style: theme.bodySmall),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: AppColors.onPrimary,
          activeTrackColor: AppColors.primary,
        ),
      ],
    );
  }
}

class _TimeTile extends StatelessWidget {
  const _TimeTile({
    required this.label,
    required this.time,
    required this.onTap,
  });

  final String label;
  final TimeOfDay time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return AppCard(
      onTap: onTap,
      color: AppColors.surfaceLight,
      showBorder: false,
      radius: AppRadius.md,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          const Icon(
            Icons.schedule_rounded,
            size: 20,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: AppSpacing.sm),
          // Etiket üstte, saat altta: yarım genişlikte bitişik yazılmasın.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.bodySmall),
                Text(_fmtTime(time), style: theme.titleMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
