import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/models/fitness_enums.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../application/onboarding_controller.dart';
import '../widgets/step_layout.dart';

class LevelStep extends ConsumerWidget {
  const LevelStep({super.key});

  static const _dayOptions = [2, 3, 4, 5, 6, 7];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(
      onboardingControllerProvider.select((s) => s.level),
    );
    final days = ref.watch(
      onboardingControllerProvider.select((s) => s.workoutDays),
    );
    final controller = ref.read(onboardingControllerProvider.notifier);

    return StepLayout(
      title: 'Seviyen nedir?',
      subtitle: 'Programların zorluğunu sana göre belirleyelim.',
      children: [
        for (final l in FitnessLevel.values) ...[
          SelectableOptionCard(
            icon: l.icon,
            title: l.label,
            subtitle: l.description,
            selected: level == l,
            onTap: () => controller.selectLevel(l),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        const SizedBox(height: AppSpacing.md),
        const SectionHeader(
          title: 'Haftada kaç gün antrenman yapacaksın?',
          leadingIcon: Icons.calendar_month_rounded,
        ),
        const SizedBox(height: AppSpacing.md),
        FilterChipRow(
          padding: EdgeInsets.zero,
          labels: [for (final d in _dayOptions) '$d gün'],
          selectedIndex: _dayOptions.indexOf(days),
          onSelected: (i) => controller.setWorkoutDays(_dayOptions[i]),
        ),
      ],
    );
  }
}
