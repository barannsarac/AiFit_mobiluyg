import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/fitness_enums.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../application/workout_providers.dart';
import '../data/models/workout_program.dart';
import 'widgets/program_card.dart';

enum _ProgramFilter {
  all('Tümü'),
  muscleGain('Kas Kazanımı'),
  fatLoss('Yağ Yakma'),
  mine('Programlarım');

  const _ProgramFilter(this.label);
  final String label;

  bool matchesCategory(WorkoutProgram p) => switch (this) {
    _ProgramFilter.muscleGain => p.category == FitnessGoal.muscleGain,
    _ProgramFilter.fatLoss => p.category == FitnessGoal.fatLoss,
    _ => true,
  };
}

class WorkoutsScreen extends ConsumerStatefulWidget {
  const WorkoutsScreen({super.key});

  @override
  ConsumerState<WorkoutsScreen> createState() => _WorkoutsScreenState();
}

class _WorkoutsScreenState extends ConsumerState<WorkoutsScreen> {
  _ProgramFilter _filter = _ProgramFilter.all;
  bool _searching = false;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matchesSearch(WorkoutProgram p) {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return true;
    return p.name.toLowerCase().contains(q) ||
        (p.targetMuscles?.toLowerCase().contains(q) ?? false);
  }

  Future<void> _refresh() async {
    ref.invalidate(programsProvider);
    try {
      await ref.read(programsProvider.future);
    } catch (_) {}
  }

  void _openCreator() => context.push(AppRoutes.programEditor());

  @override
  Widget build(BuildContext context) {
    final programs = ref.watch(programsProvider);

    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                controller: _search,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                style: Theme.of(context).textTheme.bodyLarge,
                cursorColor: AppColors.primary,
                decoration: const InputDecoration(
                  hintText: 'Program ya da kas grubu ara',
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              )
            : const Text('Antrenman Programları'),
        actions: [
          IconButton(
            tooltip: _searching ? 'Aramayı kapat' : 'Ara',
            icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded),
            onPressed: () => setState(() {
              _searching = !_searching;
              if (!_searching) _search.clear();
            }),
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: AppSpacing.sm),
          FilterChipRow(
            labels: [for (final f in _ProgramFilter.values) f.label],
            selectedIndex: _filter.index,
            onSelected: (i) =>
                setState(() => _filter = _ProgramFilter.values[i]),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              backgroundColor: AppColors.surface,
              onRefresh: _refresh,
              child: programs.when(
                skipLoadingOnRefresh: true,
                loading: () => ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    Shimmer(
                      child: Column(
                        children: [
                          for (var i = 0; i < 4; i++) ...[
                            const ProgramCardSkeleton(),
                            const SizedBox(height: AppSpacing.md),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                error: (e, _) => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [ErrorRetry(error: e, onRetry: _refresh)],
                ),
                data: _buildList,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<WorkoutProgram> all) {
    final visible = all
        .where((p) => _filter.matchesCategory(p) && _matchesSearch(p))
        .toList();
    final templates = visible.where((p) => p.isTemplate).toList();
    final mine = visible.where((p) => !p.isTemplate).toList();
    final showTemplates = _filter != _ProgramFilter.mine;
    final searching = _search.text.trim().isNotEmpty;

    void open(WorkoutProgram p) => context.push(AppRoutes.programDetail(p.id));

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      // Altta yüzen AI baloncuğu için boşluk.
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        110,
      ),
      children: [
        if (showTemplates) ...[
          const SectionHeader(title: 'Hazır Programlar'),
          const SizedBox(height: AppSpacing.md),
          if (templates.isEmpty)
            _EmptyText(
              searching
                  ? 'Aramanla eşleşen hazır program yok.'
                  : 'Bu kategoride hazır program yok.',
            ),
          for (final p in templates) ...[
            ProgramCard(program: p, onTap: () => open(p)),
            const SizedBox(height: AppSpacing.md),
          ],
          const SizedBox(height: AppSpacing.md),
        ],
        SectionHeader(
          title: 'Programlarım',
          actionLabel: '+ Program Oluştur',
          onAction: _openCreator,
        ),
        const SizedBox(height: AppSpacing.md),
        if (mine.isEmpty)
          searching ||
                  (_filter != _ProgramFilter.all &&
                      _filter != _ProgramFilter.mine)
              ? const _EmptyText('Bu filtrede programın yok.')
              : _NoProgramsCard(onCreate: _openCreator)
        else
          for (final p in mine) ...[
            ProgramCard(program: p, onTap: () => open(p)),
            const SizedBox(height: AppSpacing.md),
          ],
      ],
    );
  }
}

class _EmptyText extends StatelessWidget {
  const _EmptyText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
  );
}

class _NoProgramsCard extends StatelessWidget {
  const _NoProgramsCard({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: AppColors.primaryMuted,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.playlist_add_rounded,
              color: AppColors.primary,
              size: 32,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Henüz programın yok', style: theme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Kendi programını oluştur ya da bir hazır programı kopyalayıp '
            'özelleştir.',
            style: theme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          PrimaryButton(
            label: 'Program Oluştur',
            icon: Icons.add_rounded,
            onPressed: onCreate,
          ),
        ],
      ),
    );
  }
}
