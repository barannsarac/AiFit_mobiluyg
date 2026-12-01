import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/fitness_enums.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../application/onboarding_controller.dart';
import '../widgets/step_layout.dart';

class GenderStep extends ConsumerWidget {
  const GenderStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(
      onboardingControllerProvider.select((s) => s.gender),
    );
    final controller = ref.read(onboardingControllerProvider.notifier);

    return StepLayout(
      title: 'Cinsiyetin nedir?',
      subtitle: 'Kalori ihtiyacını doğru hesaplamamız için gerekli.',
      children: [
        for (final g in Gender.values) ...[
          SelectableOptionCard(
            icon: g.icon,
            title: g.label,
            selected: selected == g,
            onTap: () => controller.selectGender(g),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}
