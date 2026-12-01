import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/widgets/widgets.dart';
import '../application/onboarding_controller.dart';
import 'steps/birth_date_step.dart';
import 'steps/body_step.dart';
import 'steps/gender_step.dart';
import 'steps/goal_step.dart';
import 'steps/level_step.dart';
import 'steps/summary_step.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  static const _steps = <Widget>[
    GenderStep(),
    BirthDateStep(),
    BodyStep(),
    GoalStep(),
    LevelStep(),
    SummaryStep(),
  ];

  Future<void> _finish(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(onboardingControllerProvider.notifier).save();
      if (context.mounted) context.go(AppRoutes.home);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kaydedilemedi: ${friendlyErrorMessage(e)}')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingControllerProvider);
    final controller = ref.read(onboardingControllerProvider.notifier);
    final theme = Theme.of(context).textTheme;
    final progress = (state.step + 1) / OnboardingState.totalSteps;

    return PopScope(
      // Android geri tuşu ilk adımda değilse bir önceki adıma döner.
      canPop: state.step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) controller.back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.sm,
                  AppSpacing.sm,
                  AppSpacing.xl,
                  0,
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Geri',
                      onPressed: state.step == 0 || state.isSaving
                          ? null
                          : controller.back,
                      icon: Icon(
                        Icons.arrow_back_rounded,
                        color: state.step == 0
                            ? Colors.transparent
                            : AppColors.textPrimary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '${state.step + 1} / ${OnboardingState.totalSteps}',
                        textAlign: TextAlign.center,
                        style: theme.titleSmall,
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.sm,
                ),
                child: ThinProgressBar(progress: progress),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0.06, 0),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey(state.step),
                    child: _steps[state.step],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.sm,
                  AppSpacing.xl,
                  AppSpacing.lg,
                ),
                child: Row(
                  children: [
                    if (state.step > 0) ...[
                      Expanded(
                        child: AppOutlineButton(
                          label: 'Geri',
                          onPressed: state.isSaving ? null : controller.back,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                    ],
                    Expanded(
                      flex: 2,
                      child: state.isSummary
                          ? PrimaryButton(
                              label: 'Başlayalım',
                              icon: Icons.rocket_launch_rounded,
                              isLoading: state.isSaving,
                              onPressed: state.canContinue
                                  ? () => _finish(context, ref)
                                  : null,
                            )
                          : PrimaryButton(
                              label: 'İleri',
                              icon: Icons.arrow_forward_rounded,
                              onPressed: state.canContinue
                                  ? controller.next
                                  : null,
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
