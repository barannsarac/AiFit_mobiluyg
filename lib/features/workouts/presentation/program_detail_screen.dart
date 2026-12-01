import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/widgets/widgets.dart';
import '../application/workout_providers.dart';
import '../data/models/program_exercise.dart';
import '../data/models/workout_program.dart';
import '../data/workout_repository.dart';
import 'workout_launcher.dart';

class ProgramDetailScreen extends ConsumerStatefulWidget {
  const ProgramDetailScreen({super.key, required this.programId});

  final String programId;

  @override
  ConsumerState<ProgramDetailScreen> createState() =>
      _ProgramDetailScreenState();
}

class _ProgramDetailScreenState extends ConsumerState<ProgramDetailScreen> {
  bool _busy = false;

  void _showError(Object e, String prefix) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$prefix: ${friendlyErrorMessage(e)}')),
    );
  }

  Future<void> _delete(WorkoutProgram program) async {
    final ok = await showConfirmDialog(
      context,
      icon: Icons.delete_outline_rounded,
      destructive: true,
      title: 'Programı sil',
      message:
          '"${program.name}" programı silinecek. Geçmiş antrenman kayıtların '
          'korunur. Bu işlem geri alınamaz.',
      confirmLabel: 'Sil',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(workoutRepositoryProvider).deleteProgram(program.id);
      ref.invalidate(programsProvider);
      if (mounted) context.go(AppRoutes.workouts);
    } catch (e) {
      _showError(e, 'Silinemedi');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copy(ProgramDetail detail) async {
    setState(() => _busy = true);
    try {
      final p = detail.program;
      final newId = await ref
          .read(workoutRepositoryProvider)
          .saveProgram(
            name: '${p.name} (Kopyam)',
            category: p.category,
            targetMuscles: p.targetMuscles,
            durationMin: p.durationMin,
            exercises: detail.exercises,
          );
      ref.invalidate(programsProvider);
      if (mounted) context.push(AppRoutes.programEditor(id: newId));
    } catch (e) {
      _showError(e, 'Kopyalanamadı');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(programDetailProvider(widget.programId));

    return Scaffold(
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    tooltip: 'Geri',
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () => context.pop(),
                  ),
                ),
                const Spacer(),
                ErrorRetry(
                  error: e,
                  onRetry: () =>
                      ref.invalidate(programDetailProvider(widget.programId)),
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
        data: (d) => _buildContent(context, d),
      ),
    );
  }

  Widget _buildContent(BuildContext context, ProgramDetail d) {
    final theme = Theme.of(context).textTheme;
    final p = d.program;

    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                expandedHeight: 260,
                backgroundColor: AppColors.background,
                leading: _CircleIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Geri',
                  onPressed: () => context.pop(),
                ),
                actions: [
                  if (!p.isTemplate) ...[
                    _CircleIconButton(
                      icon: Icons.edit_outlined,
                      tooltip: 'Düzenle',
                      onPressed: _busy
                          ? null
                          : () =>
                                context.push(AppRoutes.programEditor(id: p.id)),
                    ),
                    _CircleIconButton(
                      icon: Icons.delete_outline_rounded,
                      tooltip: 'Sil',
                      onPressed: _busy ? null : () => _delete(p),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      ExerciseImage(
                        imageUrl: p.displayImageUrl,
                        muscleGroup: p.previewMuscleGroup,
                        radius: 0,
                      ),
                      // Metnin okunması için alttan koyulaşan geçiş.
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, AppColors.background],
                            stops: [0.45, 1],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg + 4,
                  0,
                  AppSpacing.lg + 4,
                  AppSpacing.xl,
                ),
                sliver: SliverList.list(
                  children: [
                    Text(p.name, style: theme.headlineMedium),
                    if (p.targetMuscles?.isNotEmpty ?? false) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(p.targetMuscles!, style: theme.bodyLarge),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        _InfoChip(
                          icon: Icons.fitness_center_rounded,
                          label: '${d.exercises.length} hareket',
                        ),
                        if (p.durationMin != null)
                          _InfoChip(
                            icon: Icons.timer_outlined,
                            label: '${p.durationMin} dk',
                          ),
                        _InfoChip(
                          icon: p.category.icon,
                          label: p.category.label,
                        ),
                        if (p.isTemplate)
                          const _InfoChip(
                            icon: Icons.verified_rounded,
                            label: 'Hazır program',
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    const SectionHeader(title: 'Hareketler'),
                    const SizedBox(height: AppSpacing.md),
                    for (var i = 0; i < d.exercises.length; i++) ...[
                      _ExerciseTile(index: i + 1, item: d.exercises[i]),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg + 4,
              AppSpacing.sm,
              AppSpacing.lg + 4,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (p.isTemplate) ...[
                  AppOutlineButton(
                    label: 'Kopyala ve Özelleştir',
                    icon: Icons.copy_rounded,
                    onPressed: _busy ? null : () => _copy(d),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                PrimaryButton(
                  label: 'Antrenmanı Başlat',
                  icon: Icons.play_arrow_rounded,
                  isLoading: _busy,
                  onPressed: d.exercises.isEmpty
                      ? null
                      : () async {
                          setState(() => _busy = true);
                          await startOrResumeWorkout(
                            context,
                            ref,
                            programId: p.id,
                          );
                          if (mounted) setState(() => _busy = false);
                        },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ExerciseTile extends StatelessWidget {
  const _ExerciseTile({required this.index, required this.item});

  final int index;
  final ProgramExercise item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      child: Row(
        children: [
          ExerciseImage(
            imageUrl: item.exercise.imageUrl,
            muscleGroup: item.exercise.muscleGroup,
            width: 64,
            height: 64,
            radius: AppRadius.sm,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$index. ${item.exercise.name}',
                  style: theme.titleSmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  item.setsRepsLabel,
                  style: theme.bodyMedium?.copyWith(color: AppColors.primary),
                ),
                const SizedBox(height: 2),
                Text(
                  'Dinlenme: ${item.restSec} sn • ${item.exercise.muscleGroup}',
                  style: theme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}

/// Görselin üstünde okunabilir kalan yuvarlak ikon butonu.
class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(6),
      child: IconButton.filled(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.background.withValues(alpha: 0.7),
          foregroundColor: AppColors.textPrimary,
        ),
        icon: Icon(icon),
      ),
    );
  }
}
