import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/models/workout_program.dart';

/// Program listesi kartı: solda ilk hareketin görseli, sağda ad,
/// hedef kaslar, "X hareket • Y dk" ve ok.
class ProgramCard extends StatelessWidget {
  const ProgramCard({super.key, required this.program, required this.onTap});

  final WorkoutProgram program;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          ExerciseImage(
            imageUrl: program.displayImageUrl,
            muscleGroup: program.previewMuscleGroup,
            width: 112,
            height: 88,
            radius: AppRadius.sm,
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  program.name,
                  style: theme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (program.targetMuscles?.isNotEmpty ?? false) ...[
                  const SizedBox(height: 4),
                  Text(
                    program.targetMuscles!,
                    style: theme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary.withValues(alpha: 0.85),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Text(program.summaryLabel, style: theme.bodySmall),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

/// Liste yüklenirken gösterilen iskelet kart.
class ProgramCardSkeleton extends StatelessWidget {
  const ProgramCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      padding: EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          SkeletonBox(width: 112, height: 88, radius: AppRadius.sm),
          SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 120, height: 16),
                SizedBox(height: AppSpacing.sm),
                SkeletonBox(width: 160, height: 12),
                SizedBox(height: AppSpacing.md),
                SkeletonBox(width: 100, height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
