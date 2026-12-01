import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/fitness_enums.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../application/onboarding_controller.dart';
import '../widgets/step_layout.dart';

class GoalStep extends ConsumerWidget {
  const GoalStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(
      onboardingControllerProvider.select((s) => s.goal),
    );
    final controller = ref.read(onboardingControllerProvider.notifier);

    return StepLayout(
      title: 'Hedefin ne?',
      subtitle: 'Kalori ve antrenman önerilerini buna göre ayarlayacağız.',
      children: [
        for (final g in FitnessGoal.values) ...[
          SelectableOptionCard(
            icon: g.icon,
            title: g.label,
            subtitle: g.description,
            selected: selected == g,
            onTap: () => controller.selectGoal(g),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}
