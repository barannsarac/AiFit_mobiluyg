import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';

/// "Günlük Kalori Hedefi" kartı: yenen / hedef, yatay bar, kalan kalori
/// ve sağda yüzde halkası.
class CalorieGoalCard extends StatelessWidget {
  const CalorieGoalCard({
    super.key,
    required this.consumed,
    required this.goal,
    this.onTap,
  });

  final int consumed;
  final int goal;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final hasGoal = goal > 0;
    final ratio = hasGoal ? consumed / goal : 0.0;
    final remaining = goal - consumed;
    final over = hasGoal && remaining < 0;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg + 2),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      color: AppColors.calorie,
                      size: 22,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text('Günlük Kalori Hedefi', style: theme.titleSmall),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Text.rich(
                  TextSpan(
                    text: Fmt.integer(consumed),
                    style: theme.headlineMedium?.copyWith(fontSize: 30),
                    children: [
                      TextSpan(
                        text: hasGoal
                            ? ' / ${Fmt.integer(goal)} kcal'
                            : ' kcal',
                        style: theme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ThinProgressBar(
                  progress: ratio,
                  color: over ? AppColors.warning : AppColors.primary,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  !hasGoal
                      ? 'Kalori hedefi belirlenmedi'
                      : over
                      ? '${Fmt.integer(-remaining)} kcal fazla'
                      : '${Fmt.integer(remaining)} kcal kaldı',
                  style: theme.bodyMedium?.copyWith(
                    color: over ? AppColors.warning : AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          CircularProgressRing(
            progress: ratio,
            size: 92,
            lineWidth: 8,
            color: over ? AppColors.warning : AppColors.primary,
            center: Text(
              '%${(ratio * 100).round()}',
              style: theme.titleLarge?.copyWith(fontSize: 22),
            ),
          ),
        ],
      ),
    );
  }
}
