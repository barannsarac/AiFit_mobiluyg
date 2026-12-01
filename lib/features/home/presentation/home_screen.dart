import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/notifications/notification_providers.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../profile/data/profile_repository.dart';
import '../../workouts/presentation/workout_launcher.dart';
import '../application/home_providers.dart';
import 'widgets/calorie_goal_card.dart';
import 'widgets/home_header.dart';
import 'widgets/home_skeleton.dart';
import 'widgets/today_workout_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const waterStepMl = 250;

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(currentProfileProvider);
    ref.invalidate(todayWaterProvider);
    try {
      ref.invalidate(homeDashboardProvider);
      await ref.read(homeDashboardProvider.future);
    } catch (_) {
      // Hata, ekranda "Tekrar Dene" kartı olarak gösterilir.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(homeDashboardProvider);

    // Bugünkü su değişince hatırlatıcı metinlerini ("Hedefine X L kaldı")
    // güncelle. (Ana Sayfa sekmesi hep açık kaldığı için burada dinlenir.)
    ref.listen(todayWaterProvider, (prev, next) {
      if (next.hasValue && prev?.value != next.value) {
        ref.read(reminderSyncProvider).sync();
      }
    });

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: AppColors.surface,
          onRefresh: () => _refresh(ref),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            // Altta yüzen AI baloncuğu için boşluk.
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg + 4,
              AppSpacing.lg,
              AppSpacing.lg + 4,
              100,
            ),
            children: [
              dashboard.when(
                skipLoadingOnRefresh: true,
                loading: () => const HomeSkeleton(),
                error: (error, _) => Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xxl),
                  child: ErrorRetry(error: error, onRetry: () => _refresh(ref)),
                ),
                data: (data) => _HomeContent(data: data),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeContent extends ConsumerWidget {
  const _HomeContent({required this.data});

  final HomeDashboard data;

  Future<void> _addWater(BuildContext context, WidgetRef ref) async {
    HapticFeedback.lightImpact();
    try {
      await ref.read(todayWaterProvider.notifier).add(HomeScreen.waterStepMl);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Su eklenemedi: ${friendlyErrorMessage(e)}')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = data.profile;
    final waterMl = ref.watch(todayWaterProvider).value;
    final weight = data.latestWeight?.weightKg ?? profile?.weightKg;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeHeader(
          profile: profile,
          onAvatarTap: () => context.go(AppRoutes.profile),
        ),
        const SizedBox(height: AppSpacing.xl),
        CalorieGoalCard(
          consumed: data.nutrition.calories,
          goal: profile?.dailyCalorieGoal ?? 0,
          onTap: () => context.go(AppRoutes.nutrition),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: StatCard(
                icon: Icons.fitness_center_rounded,
                title: 'Antrenman',
                value: '${data.workoutsThisWeek}',
                unit: '/ ${profile?.weeklyWorkoutGoal ?? 0}',
                onTap: () => context.go(AppRoutes.workouts),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: StatCard(
                icon: Icons.egg_alt_rounded,
                title: 'Protein',
                value: Fmt.integer(data.nutrition.proteinG),
                unit: '/ ${Fmt.integer(profile?.proteinGoalG ?? 0)} g',
                onTap: () => context.go(AppRoutes.nutrition),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: Tooltip(
                message: '+${HomeScreen.waterStepMl} ml eklemek için dokun',
                child: StatCard(
                  icon: Icons.water_drop_rounded,
                  iconColor: AppColors.water,
                  title: 'Su',
                  value: waterMl == null ? '—' : Fmt.litersFromMl(waterMl),
                  unit: '/ ${Fmt.litersFromMl(profile?.waterGoalMl ?? 0)} L',
                  onTap: () => _addWater(context, ref),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: StatCard(
                icon: Icons.monitor_weight_rounded,
                title: 'Kilo',
                value: weight == null ? '—' : Fmt.decimal(weight),
                unit: 'kg',
                onTap: () => context.go(AppRoutes.progress),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _TodayWorkout(data: data),
      ],
    );
  }
}

/// Bugünkü antrenman kartı + başlatma/devam etme işlemi.
class _TodayWorkout extends ConsumerStatefulWidget {
  const _TodayWorkout({required this.data});

  final HomeDashboard data;

  @override
  ConsumerState<_TodayWorkout> createState() => _TodayWorkoutState();
}

class _TodayWorkoutState extends ConsumerState<_TodayWorkout> {
  bool _starting = false;

  Future<void> _start() async {
    final active = widget.data.activeWorkout;
    final program = widget.data.nextProgram;
    if (active != null) {
      context.push(AppRoutes.session(active.id!));
      return;
    }
    if (program == null) {
      context.go(AppRoutes.workouts);
      return;
    }
    setState(() => _starting = true);
    await startOrResumeWorkout(context, ref, programId: program.id);
    if (mounted) setState(() => _starting = false);
  }

  @override
  Widget build(BuildContext context) {
    final program = widget.data.nextProgram;
    return TodayWorkoutCard(
      program: program,
      activeWorkout: widget.data.activeWorkout,
      isStarting: _starting,
      onStart: _start,
      onOpenProgram: () {
        final active = widget.data.activeWorkout;
        if (active != null) {
          context.push(AppRoutes.session(active.id!));
        } else if (program != null) {
          context.go(AppRoutes.programDetail(program.id));
        } else {
          context.go(AppRoutes.workouts);
        }
      },
    );
  }
}
