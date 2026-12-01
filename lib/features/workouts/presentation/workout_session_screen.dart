import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/widgets/widgets.dart';
import '../application/workout_session_controller.dart';
import 'widgets/elapsed_clock.dart';
import 'widgets/rest_timer_overlay.dart';
import 'widgets/session_set_row.dart';

class WorkoutSessionScreen extends ConsumerStatefulWidget {
  const WorkoutSessionScreen({super.key, required this.workoutLogId});

  final String workoutLogId;

  @override
  ConsumerState<WorkoutSessionScreen> createState() =>
      _WorkoutSessionScreenState();
}

class _WorkoutSessionScreenState extends ConsumerState<WorkoutSessionScreen> {
  bool _allowPop = false;
  bool _busy = false;

  WorkoutSessionController get _controller =>
      ref.read(workoutSessionProvider(widget.workoutLogId).notifier);

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  /// PopScope engelini kaldırıp ekrandan çıkar.
  void _leave(String fallbackLocation) {
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(fallbackLocation);
      }
    });
  }

  Future<void> _confirmExit() async {
    final exit = await showConfirmDialog(
      context,
      icon: Icons.exit_to_app_rounded,
      title: 'Antrenmandan çıkmak istiyor musun?',
      message:
          'Tamamladığın setler kaydedildi. Ana Sayfa\'dan kaldığın yerden '
          'devam edebilirsin.',
      cancelLabel: 'Devam Et',
      confirmLabel: 'Çık',
    );
    if (exit && mounted) _leave(AppRoutes.home);
  }

  Future<void> _run(Future<void> Function() action, String errorPrefix) async {
    try {
      await action();
    } catch (e) {
      _snack('$errorPrefix: ${friendlyErrorMessage(e)}');
    }
  }

  Future<void> _completeSet() async {
    HapticFeedback.mediumImpact();
    await _run(_controller.completeNextSet, 'Set kaydedilemedi');
  }

  Future<void> _editSet(WorkoutSessionState s, int index) async {
    final set = s.current.sets[index];
    final result = await showEditSetDialog(
      context,
      setNumber: set.setNumber,
      reps: set.reps,
      weightKg: set.weightKg,
    );
    if (result == null) return;
    await _run(
      () => _controller.editSet(
        index,
        reps: result.reps,
        weightKg: result.weightKg,
      ),
      'Set güncellenemedi',
    );
  }

  Future<void> _finish(WorkoutSessionState s) async {
    if (s.completedSets == 0) {
      final discard = await showConfirmDialog(
        context,
        icon: Icons.info_outline_rounded,
        title: 'Hiç set tamamlamadın',
        message: 'Antrenman kaydedilmeden kapatılacak.',
        confirmLabel: 'Kapat',
        destructive: true,
      );
      if (discard) await _cancel(skipConfirm: true);
      return;
    }
    if (!s.allDone) {
      final ok = await showConfirmDialog(
        context,
        icon: Icons.flag_outlined,
        title: 'Antrenmanı bitir',
        message:
            '${s.totalSets} setin ${s.completedSets} tanesini tamamladın. '
            'Antrenmanı bitirmek istiyor musun?',
        cancelLabel: 'Devam Et',
        confirmLabel: 'Bitir',
      );
      if (!ok) return;
    }
    setState(() => _busy = true);
    try {
      await _controller.finish();
      if (!mounted) return;
      setState(() => _allowPop = true);
      context.pushReplacement(AppRoutes.workoutSummary(widget.workoutLogId));
    } catch (e) {
      _snack('Antrenman bitirilemedi: ${friendlyErrorMessage(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel({bool skipConfirm = false}) async {
    if (!skipConfirm) {
      final ok = await showConfirmDialog(
        context,
        icon: Icons.delete_outline_rounded,
        destructive: true,
        title: 'Antrenmanı iptal et',
        message: 'Bu antrenman ve tamamladığın setler silinecek.',
        confirmLabel: 'İptal Et',
        cancelLabel: 'Vazgeç',
      );
      if (!ok) return;
    }
    setState(() => _busy = true);
    try {
      await _controller.cancel();
      if (mounted) _leave(AppRoutes.home);
    } catch (e) {
      _snack('İptal edilemedi: ${friendlyErrorMessage(e)}');
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openSettings(WorkoutSessionState s) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(
                  Icons.flag_rounded,
                  color: AppColors.primary,
                ),
                title: const Text('Antrenmanı Bitir'),
                subtitle: Text(
                  '${s.completedSets} / ${s.totalSets} set tamamlandı',
                ),
                onTap: () {
                  Navigator.of(sheet).pop();
                  _finish(s);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.error,
                ),
                title: const Text('Antrenmanı İptal Et'),
                subtitle: const Text('Kaydedilmeden silinir'),
                onTap: () {
                  Navigator.of(sheet).pop();
                  _cancel();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(workoutSessionProvider(widget.workoutLogId));

    // Bitmiş bir oturum açıldıysa özete yönlendir.
    ref.listen(workoutSessionProvider(widget.workoutLogId), (_, next) {
      if (next.error is WorkoutAlreadyFinished) {
        context.pushReplacement(AppRoutes.workoutSummary(widget.workoutLogId));
      }
    });

    return PopScope(
      canPop: _allowPop || !session.hasValue,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final s = session.value;
        if (s != null && s.isResting) {
          _controller.endRest();
        } else {
          _confirmExit();
        }
      },
      child: Scaffold(
        body: session.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => e is WorkoutAlreadyFinished
              ? const Center(child: CircularProgressIndicator())
              : SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton(
                            tooltip: 'Geri',
                            icon: const Icon(Icons.arrow_back_rounded),
                            onPressed: () => _leave(AppRoutes.home),
                          ),
                        ),
                        const Spacer(),
                        ErrorRetry(
                          error: e,
                          title: e is StateError
                              ? e.message
                              : 'Antrenman yüklenemedi',
                          onRetry: () => ref.invalidate(
                            workoutSessionProvider(widget.workoutLogId),
                          ),
                        ),
                        const Spacer(),
                      ],
                    ),
                  ),
                ),
          data: (s) => Stack(
            children: [
              _buildBody(context, s),
              if (s.isResting)
                Positioned.fill(
                  child: RestTimerOverlay(
                    endsAt: s.restEndsAt!,
                    totalSec: s.restTotalSec,
                    nextLabel: _nextLabel(s),
                    onAddTime: _controller.addRestTime,
                    onSkip: _controller.endRest,
                    onFinished: _controller.endRest,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _nextLabel(WorkoutSessionState s) {
    final next = s.current.nextSetIndex;
    if (next != -1) {
      return 'Sıradaki: ${s.current.sets[next].setNumber}. Set • '
          '${s.current.item.exercise.name}';
    }
    if (!s.isLast) {
      return 'Sıradaki hareket: ${s.exercises[s.currentIndex + 1].item.exercise.name}';
    }
    return 'Harika gidiyorsun!';
  }

  Widget _buildBody(BuildContext context, WorkoutSessionState s) {
    final theme = Theme.of(context).textTheme;
    final ex = s.current;
    final item = ex.item;
    final nextSet = ex.nextSetIndex;

    return SafeArea(
      child: Column(
        children: [
          // Üst bar: geri, program adı + hedef kaslar, ayarlar.
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xs,
              AppSpacing.xs,
              AppSpacing.xs,
              0,
            ),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Geri',
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: _confirmExit,
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        s.program.program.name,
                        style: theme.titleLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (s.program.program.targetMuscles != null)
                        Text(
                          s.program.program.targetMuscles!,
                          style: theme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Antrenman ayarları',
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: _busy ? null : () => _openSettings(s),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ElapsedClock(startedAt: s.log.startedAt),
          const SizedBox(height: AppSpacing.sm),
          // Hareket ilerlemesi "1 / 5".
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Önceki hareket',
                  onPressed: s.isFirst ? null : _controller.previous,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        '${s.currentIndex + 1} / ${s.exercises.length}',
                        style: theme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ThinProgressBar(
                        progress: (s.currentIndex + 1) / s.exercises.length,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Sonraki hareket',
                  onPressed: s.isLast ? null : _controller.next,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              children: [
                ExerciseImage(
                  key: ValueKey(item.exercise.id),
                  imageUrl: item.exercise.imageUrl,
                  muscleGroup: item.exercise.muscleGroup,
                  height: 200,
                  width: double.infinity,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(item.exercise.name, style: theme.headlineSmall),
                if (item.exercise.description != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(item.exercise.description!, style: theme.bodyMedium),
                ],
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _Tag(label: item.exercise.muscleGroup, highlighted: true),
                    if (item.exercise.equipment != null)
                      _Tag(label: item.exercise.equipment!),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: _InfoBox(label: 'Set', value: '${item.sets}'),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _InfoBox(label: 'Tekrar', value: item.repsLabel),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _InfoBox(
                        label: 'Dinlenme',
                        value: '${item.restSec} sn',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xs,
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < ex.sets.length; i++)
                        SessionSetRow(
                          set: ex.sets[i],
                          isNext: i == nextSet,
                          onEdit: () => _editSet(s, i),
                          onToggle: () => _run(
                            () => _controller.toggleSet(i),
                            'Set kaydedilemedi',
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              children: [
                PrimaryButton(
                  label: nextSet == -1
                      ? 'Tüm setler tamamlandı'
                      : 'Seti Tamamla',
                  icon: nextSet == -1 ? Icons.check_rounded : null,
                  onPressed: nextSet == -1 || _busy ? null : _completeSet,
                ),
                const SizedBox(height: AppSpacing.md),
                s.isLast
                    ? AppOutlineButton(
                        label: 'Antrenmanı Bitir',
                        icon: Icons.flag_rounded,
                        onPressed: _busy ? null : () => _finish(s),
                      )
                    : AppOutlineButton(
                        label: 'Sonraki Hareket',
                        icon: Icons.play_arrow_rounded,
                        onPressed: _busy ? null : _controller.next,
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(label, style: theme.bodySmall),
          const SizedBox(height: 4),
          Text(value, style: theme.titleLarge),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, this.highlighted = false});

  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: highlighted ? AppColors.primaryMuted : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: highlighted ? AppColors.primary : AppColors.border,
        ),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: highlighted ? AppColors.primary : AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
