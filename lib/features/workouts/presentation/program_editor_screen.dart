import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/fitness_enums.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/widgets/widgets.dart';
import '../application/workout_providers.dart';
import '../data/models/exercise.dart';
import '../data/models/program_exercise.dart';
import '../data/workout_repository.dart';

/// Yeni program oluşturma ([programId] null) ya da kullanıcı programını
/// düzenleme ekranı.
class ProgramEditorScreen extends ConsumerStatefulWidget {
  const ProgramEditorScreen({super.key, this.programId});

  final String? programId;

  @override
  ConsumerState<ProgramEditorScreen> createState() =>
      _ProgramEditorScreenState();
}

/// Listede sabit anahtarlı bir hareket (sürükle-bırak ve kaydırarak silme
/// için anahtar sırayla değişmemeli).
class _Entry {
  _Entry(this.key, this.item);

  final int key;
  ProgramExercise item;
}

class _ProgramEditorScreenState extends ConsumerState<ProgramEditorScreen> {
  static const _defaultDuration = 45;

  final _name = TextEditingController();
  FitnessGoal _category = FitnessGoal.muscleGain;
  int _duration = _defaultDuration;
  final List<_Entry> _entries = [];
  int _nextKey = 0;

  bool _loading = false;
  bool _saving = false;
  bool _dirty = false;
  Object? _loadError;

  bool get _isEdit => widget.programId != null;
  bool get _canSave =>
      _name.text.trim().isNotEmpty && _entries.isNotEmpty && !_saving;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() => _dirty = true));
    if (_isEdit) _load();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final d = await ref
          .read(workoutRepositoryProvider)
          .fetchProgramDetail(widget.programId!);
      if (d.program.isTemplate) {
        throw StateError('Hazır programlar düzenlenemez.');
      }
      _name.text = d.program.name;
      _category = d.program.category;
      _duration = d.program.durationMin ?? _defaultDuration;
      _entries
        ..clear()
        ..addAll(d.exercises.map((e) => _Entry(_nextKey++, e)));
      _dirty = false;
    } catch (e) {
      _loadError = e;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addExercises() async {
    final picked = await context.push<List<Exercise>>(
      AppRoutes.exercisePicker,
      extra: {for (final e in _entries) e.item.exercise.id},
    );
    if (picked == null || picked.isEmpty || !mounted) return;
    setState(() {
      for (final ex in picked) {
        _entries.add(
          _Entry(
            _nextKey++,
            ProgramExercise(
              exercise: ex,
              sets: 3,
              repsMin: 8,
              repsMax: 12,
              restSec: 60,
            ),
          ),
        );
      }
      _dirty = true;
    });
  }

  void _remove(int index) {
    final removed = _entries.removeAt(index);
    setState(() => _dirty = true);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${removed.item.exercise.name} kaldırıldı'),
          persist: false, // süre dolunca kendiliğinden kapansın
          action: SnackBarAction(
            label: 'Geri Al',
            textColor: AppColors.primary,
            onPressed: () {
              if (!mounted) return;
              setState(
                () =>
                    _entries.insert(math.min(index, _entries.length), removed),
              );
            },
          ),
        ),
      );
  }

  void _update(int index, ProgramExercise item) => setState(() {
    _entries[index].item = item;
    _dirty = true;
  });

  /// Hedef kaslar hareketlerin kas gruplarından türetilir (sırayla, tekrarsız).
  String? get _targetMuscles {
    final groups = <String>[];
    for (final e in _entries) {
      final g = e.item.exercise.muscleGroup;
      if (g.isNotEmpty && !groups.contains(g)) groups.add(g);
    }
    return groups.isEmpty ? null : groups.join(', ');
  }

  Future<void> _save() async {
    if (!_canSave) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      final id = await ref
          .read(workoutRepositoryProvider)
          .saveProgram(
            programId: widget.programId,
            name: _name.text,
            category: _category,
            targetMuscles: _targetMuscles,
            durationMin: _duration,
            exercises: [for (final e in _entries) e.item],
          );
      ref.invalidate(programsProvider);
      ref.invalidate(programDetailProvider(id));
      _dirty = false;
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Program kaydedildi')));
      context.go(AppRoutes.programDetail(id));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kaydedilemedi: ${friendlyErrorMessage(e)}')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmLeave() async {
    final leave = await showConfirmDialog(
      context,
      icon: Icons.edit_off_rounded,
      title: 'Değişiklikler kaydedilmedi',
      message: 'Çıkarsan yaptığın değişiklikler kaybolacak.',
      cancelLabel: 'Kal',
      confirmLabel: 'Çık',
      destructive: true,
    );
    if (leave && mounted) {
      _dirty = false;
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEdit ? 'Programı Düzenle' : 'Yeni Program'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
            ? Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Center(
                  child: ErrorRetry(
                    error: _loadError!,
                    title: 'Program açılamadı',
                    onRetry: _load,
                  ),
                ),
              )
            : _buildForm(context),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final missing = <String>[
      if (_name.text.trim().isEmpty) 'program adı',
      if (_entries.isEmpty) 'en az bir hareket',
    ];

    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  0,
                ),
                sliver: SliverList.list(
                  children: [
                    AppTextField(
                      controller: _name,
                      label: 'Program Adı',
                      hint: 'Ör. Üst Vücut Günü',
                      icon: Icons.edit_note_rounded,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.done,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text('Kategori', style: theme.titleSmall),
                    const SizedBox(height: AppSpacing.sm),
                    FilterChipRow(
                      padding: EdgeInsets.zero,
                      labels: [for (final g in FitnessGoal.values) g.label],
                      selectedIndex: _category.index,
                      onSelected: (i) => setState(() {
                        _category = FitnessGoal.values[i];
                        _dirty = true;
                      }),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.timer_outlined,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              'Tahmini süre',
                              style: theme.titleSmall,
                            ),
                          ),
                          _Stepper(
                            value: '$_duration dk',
                            onMinus: _duration > 10
                                ? () => setState(() {
                                    _duration -= 5;
                                    _dirty = true;
                                  })
                                : null,
                            onPlus: _duration < 180
                                ? () => setState(() {
                                    _duration += 5;
                                    _dirty = true;
                                  })
                                : null,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    SectionHeader(
                      title: 'Hareketler (${_entries.length})',
                      actionLabel: '+ Hareket Ekle',
                      onAction: _addExercises,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _entries.isEmpty
                          ? 'Programına hareket ekleyerek başla.'
                          : 'Sıralamak için tutamaçtan sürükle, silmek için '
                                'sola kaydır.',
                      style: theme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ),
              ),
              if (_entries.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: AppCard(
                      onTap: _addExercises,
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.add_circle_outline_rounded,
                            size: 40,
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text('Hareket Ekle', style: theme.titleMedium),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  sliver: SliverReorderableList(
                    itemCount: _entries.length,
                    onReorderItem: (oldIndex, newIndex) => setState(() {
                      _entries.insert(newIndex, _entries.removeAt(oldIndex));
                      _dirty = true;
                    }),
                    proxyDecorator: (child, _, _) =>
                        Material(type: MaterialType.transparency, child: child),
                    itemBuilder: (context, i) {
                      final entry = _entries[i];
                      return Padding(
                        key: ValueKey(entry.key),
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: Dismissible(
                          key: ValueKey('dismiss-${entry.key}'),
                          direction: DismissDirection.endToStart,
                          onDismissed: (_) => _remove(i),
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(
                              right: AppSpacing.xl,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                            ),
                            child: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppColors.error,
                            ),
                          ),
                          child: _EntryCard(
                            index: i,
                            item: entry.item,
                            onChanged: (item) => _update(i, item),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xl)),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (missing.isNotEmpty) ...[
                  Text(
                    'Kaydetmek için ${missing.join(' ve ')} gerekli.',
                    style: theme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                PrimaryButton(
                  label: 'Kaydet',
                  icon: Icons.check_rounded,
                  isLoading: _saving,
                  onPressed: _canSave ? _save : null,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Düzenleyicide tek hareket kartı: sürükleme tutamacı, görsel, ad ve
/// set / tekrar / dinlenme ayarları.
class _EntryCard extends StatelessWidget {
  const _EntryCard({
    required this.index,
    required this.item,
    required this.onChanged,
  });

  final int index;
  final ProgramExercise item;
  final ValueChanged<ProgramExercise> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final ex = item.exercise;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        children: [
          Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: const Padding(
                  padding: EdgeInsets.only(right: AppSpacing.sm),
                  child: Icon(
                    Icons.drag_indicator_rounded,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              ExerciseImage(
                imageUrl: ex.imageUrl,
                muscleGroup: ex.muscleGroup,
                width: 48,
                height: 48,
                radius: AppRadius.sm,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${index + 1}. ${ex.name}',
                      style: theme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(ex.muscleGroup, style: theme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _LabeledStepper(
                  label: 'Set',
                  value: '${item.sets}',
                  onMinus: item.sets > 1
                      ? () => onChanged(item.copyWith(sets: item.sets - 1))
                      : null,
                  onPlus: item.sets < 10
                      ? () => onChanged(item.copyWith(sets: item.sets + 1))
                      : null,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _LabeledStepper(
                  label: 'Dinlenme',
                  value: '${item.restSec} sn',
                  onMinus: item.restSec > 0
                      ? () =>
                            onChanged(item.copyWith(restSec: item.restSec - 15))
                      : null,
                  onPlus: item.restSec < 300
                      ? () =>
                            onChanged(item.copyWith(restSec: item.restSec + 15))
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _LabeledStepper(
                  label: 'Min tekrar',
                  value: '${item.repsMin}',
                  onMinus: item.repsMin > 1
                      ? () =>
                            onChanged(item.copyWith(repsMin: item.repsMin - 1))
                      : null,
                  onPlus: item.repsMin < item.repsMax
                      ? () =>
                            onChanged(item.copyWith(repsMin: item.repsMin + 1))
                      : null,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _LabeledStepper(
                  label: 'Maks tekrar',
                  value: '${item.repsMax}',
                  onMinus: item.repsMax > item.repsMin
                      ? () =>
                            onChanged(item.copyWith(repsMax: item.repsMax - 1))
                      : null,
                  onPlus: item.repsMax < 50
                      ? () =>
                            onChanged(item.copyWith(repsMax: item.repsMax + 1))
                      : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LabeledStepper extends StatelessWidget {
  const _LabeledStepper({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      // Etiket üstte, −/değer/+ altta: dar ekranda etiket kesilmez.
      child: Column(
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          _Stepper(value: value, onMinus: onMinus, onPlus: onPlus, dense: true),
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.onMinus,
    required this.onPlus,
    this.dense = false,
  });

  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final size = dense ? 32.0 : 40.0;
    Widget button(IconData icon, VoidCallback? onTap, String tooltip) =>
        SizedBox.square(
          dimension: size,
          child: IconButton(
            tooltip: tooltip,
            padding: EdgeInsets.zero,
            iconSize: dense ? 18 : 22,
            onPressed: onTap,
            color: AppColors.primary,
            disabledColor: AppColors.textMuted,
            icon: Icon(icon),
          ),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(Icons.remove_rounded, onMinus, 'Azalt'),
        SizedBox(
          width: dense ? 44 : 56,
          child: Text(
            value,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        button(Icons.add_rounded, onPlus, 'Artır'),
      ],
    );
  }
}
