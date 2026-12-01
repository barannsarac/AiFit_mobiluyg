import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../data/exercise_repository.dart';
import '../data/models/exercise.dart';

/// Egzersiz kütüphanesinden çoklu seçim. Seçilenleri `List<Exercise>`
/// olarak `context.pop` ile döndürür.
class ExercisePickerScreen extends ConsumerStatefulWidget {
  const ExercisePickerScreen({super.key, this.excludedIds = const {}});

  /// Programda zaten olan hareketler (tekrar eklenemez).
  final Set<String> excludedIds;

  @override
  ConsumerState<ExercisePickerScreen> createState() =>
      _ExercisePickerScreenState();
}

class _ExercisePickerScreenState extends ConsumerState<ExercisePickerScreen> {
  static const _groups = <(String, Set<String>)>[
    ('Tümü', {}),
    ('Göğüs', {'Göğüs'}),
    ('Sırt', {'Sırt'}),
    ('Bacak', {'Bacak'}),
    ('Omuz', {'Omuz'}),
    ('Kol', {'Biceps', 'Triceps'}),
    ('Karın', {'Karın'}),
  ];

  final _search = TextEditingController();
  int _group = 0;

  /// Seçim sırası korunur (programa bu sırayla eklenir).
  final List<Exercise> _selected = [];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(Exercise e) {
    final groups = _groups[_group].$2;
    if (groups.isNotEmpty && !groups.contains(e.muscleGroup)) return false;
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return true;
    return e.name.toLowerCase().contains(q) ||
        e.muscleGroup.toLowerCase().contains(q) ||
        (e.equipment?.toLowerCase().contains(q) ?? false);
  }

  void _toggle(Exercise e) => setState(() {
    if (!_selected.remove(e)) _selected.add(e);
  });

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(exerciseLibraryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Hareket Ekle')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              cursorColor: AppColors.primary,
              decoration: InputDecoration(
                hintText: 'Hareket, kas grubu ya da ekipman ara',
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.textSecondary,
                ),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Temizle',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(_search.clear),
                      ),
              ),
            ),
          ),
          FilterChipRow(
            labels: [for (final g in _groups) g.$1],
            selectedIndex: _group,
            onSelected: (i) => setState(() => _group = i),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: library.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Center(
                  child: ErrorRetry(
                    error: e,
                    onRetry: () => ref.invalidate(exerciseLibraryProvider),
                  ),
                ),
              ),
              data: (all) {
                final items = all.where(_matches).toList();
                if (items.isEmpty) {
                  return Center(
                    child: Text(
                      'Aramanla eşleşen hareket bulunamadı.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  itemCount: items.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, i) {
                    final e = items[i];
                    final already = widget.excludedIds.contains(e.id);
                    return _ExerciseRow(
                      exercise: e,
                      selected: already || _selected.contains(e),
                      disabled: already,
                      onTap: already ? null : () => _toggle(e),
                    );
                  },
                );
              },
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
              child: PrimaryButton(
                label: _selected.isEmpty
                    ? 'Hareket seç'
                    : '${_selected.length} Hareketi Ekle',
                icon: Icons.add_rounded,
                onPressed: _selected.isEmpty
                    ? null
                    : () => context.pop(List<Exercise>.of(_selected)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({
    required this.exercise,
    required this.selected,
    required this.disabled,
    required this.onTap,
  });

  final Exercise exercise;
  final bool selected;
  final bool disabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Opacity(
      opacity: disabled ? 0.5 : 1,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected && !disabled ? AppColors.primary : AppColors.border,
            width: selected && !disabled ? 1.5 : 1,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm + 2),
              child: Row(
                children: [
                  ExerciseImage(
                    imageUrl: exercise.imageUrl,
                    muscleGroup: exercise.muscleGroup,
                    width: 60,
                    height: 60,
                    radius: AppRadius.sm,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(exercise.name, style: theme.titleSmall),
                        const SizedBox(height: 4),
                        Text(
                          [
                            exercise.muscleGroup,
                            if (exercise.equipment != null) exercise.equipment!,
                            if (disabled) 'Programda var',
                          ].join(' • '),
                          style: theme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: selected ? AppColors.primary : AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
