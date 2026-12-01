import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/fitness_calculator.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../application/onboarding_controller.dart';
import '../widgets/step_layout.dart';

class SummaryStep extends ConsumerWidget {
  const SummaryStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingControllerProvider);
    final controller = ref.read(onboardingControllerProvider.notifier);
    final goals = state.goals;
    final theme = Theme.of(context).textTheme;
    if (goals == null) return const SizedBox.shrink();

    final age = FitnessCalculator.ageFromBirthDate(state.birthDate!);
    final bmr = FitnessCalculator.bmr(
      gender: state.gender!,
      weightKg: state.weightKg,
      heightCm: state.heightCm,
      age: age,
    );
    final tdee = FitnessCalculator.tdee(
      bmr: bmr,
      workoutDaysPerWeek: state.workoutDays,
    );
    final edited = goals != state.recommendedGoals;

    return StepLayout(
      title: 'Planın hazır! 🎯',
      subtitle:
          'Bilgilerine göre günlük hedeflerini hesapladık. '
          'İstersen −/+ ile düzenleyebilirsin.',
      children: [
        AppCard(
          child: Row(
            children: [
              Expanded(
                child: _InfoTile(
                  label: 'Bazal metabolizma',
                  value: '${Fmt.integer(bmr)} kcal',
                ),
              ),
              Expanded(
                child: _InfoTile(
                  label: 'Günlük harcama',
                  value: '${Fmt.integer(tdee)} kcal',
                ),
              ),
              Expanded(
                child: _InfoTile(label: 'Hedef', value: state.goal!.label),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _GoalRow(
          icon: Icons.local_fire_department_rounded,
          iconColor: AppColors.calorie,
          label: 'Günlük Kalori',
          value: Fmt.integer(goals.calories),
          unit: 'kcal',
          onChange: (d) => controller.adjustGoal(GoalField.calories, d),
        ),
        _GoalRow(
          icon: Icons.egg_alt_rounded,
          iconColor: AppColors.protein,
          label: 'Protein',
          value: Fmt.integer(goals.proteinG),
          unit: 'g',
          onChange: (d) => controller.adjustGoal(GoalField.protein, d),
        ),
        _GoalRow(
          icon: Icons.bakery_dining_rounded,
          iconColor: AppColors.carb,
          label: 'Karbonhidrat',
          value: Fmt.integer(goals.carbG),
          unit: 'g',
          onChange: (d) => controller.adjustGoal(GoalField.carb, d),
        ),
        _GoalRow(
          icon: Icons.water_drop_outlined,
          iconColor: AppColors.fat,
          label: 'Yağ',
          value: Fmt.integer(goals.fatG),
          unit: 'g',
          onChange: (d) => controller.adjustGoal(GoalField.fat, d),
        ),
        _GoalRow(
          icon: Icons.water_drop_rounded,
          iconColor: AppColors.water,
          label: 'Su',
          value: Fmt.litersFromMl(goals.waterMl),
          unit: 'L',
          onChange: (d) => controller.adjustGoal(GoalField.water, d),
        ),
        AppCard(
          child: Row(
            children: [
              const Icon(
                Icons.fitness_center_rounded,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text('Haftalık antrenman', style: theme.titleSmall),
              ),
              Text('${state.workoutDays} gün', style: theme.titleMedium),
            ],
          ),
        ),
        if (edited) ...[
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: TextButton.icon(
              onPressed: controller.resetGoals,
              icon: const Icon(Icons.restart_alt_rounded),
              label: const Text('Önerilen değerlere dön'),
            ),
          ),
        ],
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(label, style: theme.bodySmall, textAlign: TextAlign.center),
        const SizedBox(height: 4),
        Text(value, style: theme.titleSmall, textAlign: TextAlign.center),
      ],
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.unit,
    required this.onChange,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String unit;
  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            Icon(icon, color: iconColor),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(label, style: theme.titleSmall)),
            IconButton(
              tooltip: '$label azalt',
              onPressed: () => onChange(-1),
              icon: const Icon(
                Icons.remove_circle_outline_rounded,
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(
              width: 92,
              child: Text.rich(
                TextSpan(
                  text: value,
                  style: theme.titleMedium,
                  children: [TextSpan(text: ' $unit', style: theme.bodySmall)],
                ),
                textAlign: TextAlign.center,
              ),
            ),
            IconButton(
              tooltip: '$label artır',
              onPressed: () => onChange(1),
              icon: const Icon(
                Icons.add_circle_outline_rounded,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
