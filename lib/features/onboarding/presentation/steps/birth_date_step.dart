import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/fitness_calculator.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../application/onboarding_controller.dart';
import '../widgets/step_layout.dart';

class BirthDateStep extends ConsumerWidget {
  const BirthDateStep({super.key});

  static const minimumAge = 13;

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    DateTime? current,
  ) async {
    final now = DateTime.now();
    final last = DateTime(now.year - minimumAge, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime(now.year - 25, 1, 1),
      firstDate: DateTime(now.year - 100),
      lastDate: last,
      initialDatePickerMode: DatePickerMode.year,
      helpText: 'Doğum tarihini seç',
      cancelText: 'Vazgeç',
      confirmText: 'Seç',
      fieldLabelText: 'Doğum tarihi',
      errorFormatText: 'Geçersiz tarih',
      errorInvalidText: 'En az $minimumAge yaşında olmalısın',
    );
    if (picked != null) {
      ref.read(onboardingControllerProvider.notifier).setBirthDate(picked);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final birthDate = ref.watch(
      onboardingControllerProvider.select((s) => s.birthDate),
    );
    final theme = Theme.of(context).textTheme;

    return StepLayout(
      title: 'Doğum tarihin?',
      subtitle: 'Yaşın, metabolizma hızını hesaplamada kullanılır.',
      children: [
        AppCard(
          onTap: () => _pick(context, ref, birthDate),
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              const Icon(
                Icons.cake_rounded,
                color: AppColors.primary,
                size: 40,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                birthDate == null ? 'Tarih seç' : Fmt.longDate(birthDate),
                style: theme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                birthDate == null
                    ? 'Seçmek için dokun'
                    : '${FitnessCalculator.ageFromBirthDate(birthDate)} yaşındasın',
                style: theme.bodyMedium?.copyWith(
                  color: birthDate == null
                      ? AppColors.textSecondary
                      : AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
