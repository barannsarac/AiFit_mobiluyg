import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../workouts/data/models/workout_log.dart';
import '../../../workouts/data/models/workout_program.dart';

/// "Bugünkü Antrenman" kartı. Devam eden bir antrenman varsa onu gösterir
/// ve "Antrenmana Devam Et" der; yoksa sıradaki programı ve
/// "Antrenmanı Başlat" butonunu gösterir.
class TodayWorkoutCard extends StatelessWidget {
  const TodayWorkoutCard({
    super.key,
    required this.program,
    required this.onStart,
    required this.onOpenProgram,
    this.isStarting = false,
    this.activeWorkout,
  });

  final WorkoutProgram? program;
  final WorkoutLog? activeWorkout;
  final VoidCallback onStart;

  /// Program satırına basınca (detay ya da program listesi).
  final VoidCallback onOpenProgram;
  final bool isStarting;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final p = program;
    final active = activeWorkout;

    final String title;
    final String? details;
    if (active != null) {
      title = active.programName ?? 'Devam eden antrenman';
      details = 'Kaldığın yerden devam et';
    } else if (p != null) {
      title = [
        p.name,
        if (p.targetMuscles != null) p.targetMuscles,
      ].join(' • ');
      details = p.summaryLabel;
    } else {
      title = 'Henüz program yok';
      details = 'Hazır programlara göz atarak başlayabilirsin.';
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                active != null ? Icons.timer_outlined : Icons.bolt_rounded,
                color: AppColors.primary,
                size: 22,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                active != null ? 'Devam Eden Antrenman' : 'Bugünkü Antrenman',
                style: theme.titleSmall,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          InkWell(
            onTap: onOpenProgram,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Row(
              children: [
                if (p != null && active == null) ...[
                  ExerciseImage(
                    imageUrl: p.displayImageUrl,
                    muscleGroup: p.previewMuscleGroup,
                    width: 56,
                    height: 56,
                    radius: AppRadius.sm,
                  ),
                  const SizedBox(width: AppSpacing.md),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.titleMedium),
                      const SizedBox(height: AppSpacing.xs),
                      Text(details, style: theme.bodyMedium),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: active != null
                ? 'Antrenmana Devam Et'
                : p == null
                ? 'Programlara Göz At'
                : 'Antrenmanı Başlat',
            icon: Icons.play_arrow_rounded,
            isLoading: isStarting,
            onPressed: onStart,
          ),
        ],
      ),
    );
  }
}
