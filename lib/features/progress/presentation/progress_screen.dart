import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../profile/data/profile_repository.dart';
import '../application/progress_providers.dart';
import 'widgets/body_sheets.dart';
import 'widgets/weight_chart_card.dart';

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(weightChartProvider);
    ref.invalidate(progressStatsProvider);
    ref.invalidate(latestWeightProvider);
    ref.invalidate(currentProfileProvider);
    try {
      await Future.wait([
        ref.read(weightChartProvider.future),
        ref.read(progressStatsProvider.future),
      ]);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(selectedProgressPeriodProvider);
    final chart = ref.watch(weightChartProvider);
    final stats = ref.watch(progressStatsProvider);
    final profile = ref.watch(currentProfileProvider).value;
    final latest = ref.watch(latestWeightProvider).value;
    final currentWeight = latest?.weightKg ?? profile?.weightKg;

    return Scaffold(
      appBar: AppBar(title: const Text('İlerleme')),
      body: RefreshIndicator(
        color: AppColors.primary,
        backgroundColor: AppColors.surface,
        onRefresh: () => _refresh(ref),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          // Altta yüzen AI baloncuğu için boşluk.
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            110,
          ),
          children: [
            FilterChipRow(
              padding: EdgeInsets.zero,
              labels: [for (final p in ProgressPeriod.values) p.label],
              selectedIndex: period.index,
              onSelected: (i) => ref
                  .read(selectedProgressPeriodProvider.notifier)
                  .select(ProgressPeriod.values[i]),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (chart.hasError && !chart.hasValue)
              ErrorRetry(
                error: chart.error!,
                title: 'Kilo verisi yüklenemedi',
                onRetry: () => ref.invalidate(weightChartProvider),
              )
            else
              WeightChartCard(
                // Dönem değişirken (isReloading) eski dönemin grafiği gösterilmez.
                data: chart.isReloading ? null : chart.value,
                loading: !chart.hasValue || chart.isReloading,
                latestWeightKg: currentWeight,
                goal: profile?.goal,
              ),
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(title: 'İstatistikler'),
            const SizedBox(height: AppSpacing.md),
            if (stats.hasError && !stats.hasValue)
              ErrorRetry(
                error: stats.error!,
                title: 'İstatistikler yüklenemedi',
                onRetry: () => ref.invalidate(progressStatsProvider),
              )
            else
              _StatsRow(stats: stats.isReloading ? null : stats.value),
            const SizedBox(height: AppSpacing.xl),
            _BodyInfoCard(
              heightCm: profile?.heightCm,
              weightKg: currentWeight,
              onEditHeight: () =>
                  showEditHeightSheet(context, initialCm: profile?.heightCm),
              onEditWeight: () =>
                  showAddWeightSheet(context, initialKg: currentWeight),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.stats});

  /// null = yükleniyor.
  final ProgressStats? stats;

  @override
  Widget build(BuildContext context) {
    final s = stats;
    final minutes = s?.totalMinutes ?? 0;
    // 1 saatin altındaysa "45 dk", üstündeyse "18,5 saat".
    final (durationValue, durationUnit) = minutes < 60
        ? ('$minutes', 'dk')
        : (Fmt.decimal(minutes / 60), 'saat');

    return Row(
      children: [
        Expanded(
          child: StatCard(
            icon: Icons.fitness_center_rounded,
            title: 'Antrenman',
            value: s == null ? '—' : '${s.workouts}',
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: StatCard(
            icon: Icons.timer_outlined,
            title: 'Toplam Süre',
            value: s == null ? '—' : durationValue,
            unit: s == null ? null : durationUnit,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: StatCard(
            icon: Icons.local_fire_department_rounded,
            iconColor: AppColors.calorie,
            title: 'Kalori',
            value: s == null ? '—' : Fmt.integer(s.calories),
            unit: s == null ? null : 'kcal',
          ),
        ),
      ],
    );
  }
}

class _BodyInfoCard extends StatelessWidget {
  const _BodyInfoCard({
    required this.heightCm,
    required this.weightKg,
    required this.onEditHeight,
    required this.onEditWeight,
  });

  final double? heightCm;
  final double? weightKg;
  final VoidCallback onEditHeight;
  final VoidCallback onEditWeight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Vücut Bilgileri', style: theme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          _InfoRow(
            icon: Icons.height_rounded,
            label: 'Boy',
            value: heightCm == null ? '—' : '${heightCm!.round()} cm',
            editTooltip: 'Boyu düzenle',
            onEdit: onEditHeight,
          ),
          const Divider(height: 1),
          _InfoRow(
            icon: Icons.monitor_weight_outlined,
            label: 'Kilo',
            value: weightKg == null ? '—' : '${Fmt.decimal(weightKg!)} kg',
            editTooltip: 'Kilo ekle',
            onEdit: onEditWeight,
          ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(label: '+ Kilo Ekle', onPressed: onEditWeight),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.editTooltip,
    required this.onEdit,
  });

  final IconData icon;
  final String label;
  final String value;
  final String editTooltip;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 22),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(label, style: theme.bodyLarge)),
          Text(value, style: theme.titleMedium),
          IconButton(
            tooltip: editTooltip,
            onPressed: onEdit,
            icon: const Icon(
              Icons.edit_outlined,
              size: 20,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
