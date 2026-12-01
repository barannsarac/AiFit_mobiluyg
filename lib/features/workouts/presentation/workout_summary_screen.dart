import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../application/workout_summary_provider.dart';

class WorkoutSummaryScreen extends ConsumerWidget {
  const WorkoutSummaryScreen({super.key, required this.workoutLogId});

  final String workoutLogId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(workoutSummaryProvider(workoutLogId));
    void goHome() => context.go(AppRoutes.home);

    return PopScope(
      // Geri tuşu oturuma değil Ana Sayfa'ya götürür.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) goHome();
      },
      child: Scaffold(
        body: SafeArea(
          child: summary.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Center(
                child: ErrorRetry(
                  error: e,
                  onRetry: () =>
                      ref.invalidate(workoutSummaryProvider(workoutLogId)),
                ),
              ),
            ),
            data: (s) => _SummaryBody(summary: s, onHome: goHome),
          ),
        ),
      ),
    );
  }
}

class _SummaryBody extends StatelessWidget {
  const _SummaryBody({required this.summary, required this.onHome});

  final WorkoutSummary summary;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final programName = summary.log.programName ?? 'Antrenman';

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.xxl,
              AppSpacing.xl,
              AppSpacing.lg,
            ),
            children: [
              const Center(
                child: CircularProgressRing(
                  progress: 1,
                  size: 140,
                  lineWidth: 10,
                  center: Icon(
                    Icons.emoji_events_rounded,
                    size: 64,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'Tebrikler! 🎉',
                style: theme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '$programName antrenmanını tamamladın. '
                'Hedeflerine bir adım daha yaklaştın!',
                style: theme.bodyLarge?.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xxl),
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      icon: Icons.timer_outlined,
                      title: 'Toplam Süre',
                      value: '${summary.durationMin}',
                      unit: 'dk',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: StatCard(
                      icon: Icons.check_circle_outline_rounded,
                      title: 'Tamamlanan Set',
                      value: '${summary.completedSets}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      icon: Icons.fitness_center_rounded,
                      title: 'Toplam Hacim',
                      value: Fmt.integer(summary.totalVolumeKg),
                      unit: 'kg',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: StatCard(
                      icon: Icons.local_fire_department_rounded,
                      iconColor: AppColors.calorie,
                      title: 'Yakılan Kalori',
                      value: '~${Fmt.integer(summary.calories)}',
                      unit: 'kcal',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Hacim = ağırlık × tekrar toplamı. Kalori tahmini: '
                'MET 5 × kilo × süre (saat).',
                style: theme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.lg,
          ),
          child: PrimaryButton(
            label: 'Ana Sayfa\'ya Dön',
            icon: Icons.home_rounded,
            onPressed: onHome,
          ),
        ),
      ],
    );
  }
}
