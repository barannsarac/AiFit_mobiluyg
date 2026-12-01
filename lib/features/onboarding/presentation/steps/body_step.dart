import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../application/onboarding_controller.dart';
import '../widgets/step_layout.dart';
import '../widgets/value_adjust_card.dart';

class BodyStep extends ConsumerWidget {
  const BodyStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final height = ref.watch(
      onboardingControllerProvider.select((s) => s.heightCm),
    );
    final weight = ref.watch(
      onboardingControllerProvider.select((s) => s.weightKg),
    );
    final controller = ref.read(onboardingControllerProvider.notifier);

    return StepLayout(
      title: 'Boyun ve kilon?',
      subtitle: 'İlerlemeni takip etmek için başlangıç noktan.',
      children: [
        ValueAdjustCard(
          label: 'Boy',
          icon: Icons.height_rounded,
          value: height,
          unit: 'cm',
          min: 120,
          max: 230,
          step: 1,
          onChanged: controller.setHeight,
        ),
        const SizedBox(height: AppSpacing.lg),
        ValueAdjustCard(
          label: 'Kilo',
          icon: Icons.monitor_weight_outlined,
          value: weight,
          unit: 'kg',
          min: 30,
          max: 250,
          step: 0.5,
          onChanged: controller.setWeight,
        ),
      ],
    );
  }
}
