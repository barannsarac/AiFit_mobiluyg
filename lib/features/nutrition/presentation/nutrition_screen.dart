import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../profile/data/models/user_profile.dart';
import '../../profile/data/profile_repository.dart';
import '../application/nutrition_providers.dart';
import '../data/models/daily_nutrition.dart';
import '../data/models/meal.dart';
import '../data/models/water_log.dart';
import 'widgets/add_macros_sheet.dart';
import 'widgets/edit_goals_sheet.dart';
import 'widgets/water_tracker_card.dart';

class NutritionScreen extends ConsumerStatefulWidget {
  const NutritionScreen({super.key});

  @override
  ConsumerState<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends ConsumerState<NutritionScreen> {
  /// Kaydırılıp SnackBar'da geri alınmayı bekleyen girişler (henüz silinmedi).
  final Set<String> _pendingDelete = {};
  bool _waterBusy = false;

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _refresh() async {
    ref.invalidate(mealsForSelectedDateProvider);
    ref.invalidate(waterLogsForSelectedDateProvider);
    ref.invalidate(currentProfileProvider);
    try {
      await Future.wait([
        ref.read(mealsForSelectedDateProvider.future),
        ref.read(waterLogsForSelectedDateProvider.future),
      ]);
    } catch (_) {}
  }

  /// Kaydırılan girişi gizler; "Geri Al"a basılmazsa SnackBar kapanınca siler.
  void _onDismissed(Meal meal) {
    final id = meal.id!;
    setState(() => _pendingDelete.add(id));
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    final actions = ref.read(nutritionActionsProvider);
    messenger
        .showSnackBar(
          SnackBar(
            content: Text('"${meal.name}" silindi'),
            duration: const Duration(seconds: 4),
            // Aksiyonlu SnackBar varsayılan olarak kapanmaz; süre dolunca kapansın.
            persist: false,
            action: SnackBarAction(
              label: 'Geri Al',
              textColor: AppColors.primary,
              onPressed: () {},
            ),
          ),
        )
        .closed
        .then((reason) async {
          if (reason == SnackBarClosedReason.action) {
            if (mounted) setState(() => _pendingDelete.remove(id));
            return;
          }
          try {
            await actions.deleteMeal(id);
          } catch (e) {
            _snack('Silinemedi: ${friendlyErrorMessage(e)}');
          } finally {
            if (mounted) setState(() => _pendingDelete.remove(id));
          }
        });
  }

  Future<void> _water(Future<void> Function() action) async {
    setState(() => _waterBusy = true);
    try {
      await action();
    } catch (e) {
      _snack('Su kaydedilemedi: ${friendlyErrorMessage(e)}');
    } finally {
      if (mounted) setState(() => _waterBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final date = ref.watch(selectedNutritionDateProvider);
    final dateCtrl = ref.read(selectedNutritionDateProvider.notifier);
    final profile = ref.watch(currentProfileProvider).value;
    final meals = ref.watch(mealsForSelectedDateProvider);
    final water = ref.watch(waterLogsForSelectedDateProvider);
    final isToday = dateCtrl.isToday;

    return Scaffold(
      appBar: AppBar(title: const Text('Beslenme Takibi')),
      body: RefreshIndicator(
        color: AppColors.primary,
        backgroundColor: AppColors.surface,
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          // Altta yüzen AI baloncuğu için boşluk.
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            110,
          ),
          children: [
            _DateSelector(
              date: date,
              isToday: isToday,
              onPrevious: dateCtrl.previous,
              onNext: isToday ? null : dateCtrl.next,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (meals.hasError && !meals.hasValue)
              ErrorRetry(
                error: meals.error!,
                onRetry: () => ref.invalidate(mealsForSelectedDateProvider),
              )
            else
              _NutritionSection(
                profile: profile,
                // Tarih değişince (isReloading) önceki günün verisi gösterilmez.
                meals:
                    (meals.isReloading
                            ? const <Meal>[]
                            : meals.value ?? const <Meal>[])
                        .where((m) => !_pendingDelete.contains(m.id))
                        .toList(),
                loading: !meals.hasValue || meals.isReloading,
                isToday: isToday,
                onEditGoals: () => showEditGoalsSheet(context, profile),
                onAdd: () => showAddMacrosSheet(context),
                onDismissed: _onDismissed,
              ),
            const SizedBox(height: AppSpacing.lg),
            if (water.hasError && !water.hasValue)
              ErrorRetry(
                error: water.error!,
                title: 'Su verisi yüklenemedi',
                onRetry: () => ref.invalidate(waterLogsForSelectedDateProvider),
              )
            else
              Builder(
                builder: (context) {
                  final logs = water.isReloading
                      ? const <WaterLog>[]
                      : water.value ?? const <WaterLog>[];
                  final actions = ref.read(nutritionActionsProvider);
                  return WaterTrackerCard(
                    totalMl: logs.fold(0, (sum, l) => sum + l.amountMl),
                    goalMl: profile?.waterGoalMl ?? 0,
                    canRemove: logs.isNotEmpty,
                    busy: _waterBusy || !water.hasValue || water.isReloading,
                    allowCelebration: !water.isReloading,
                    onAdd: (ml) => _water(() => actions.addWater(ml)),
                    onRemoveLast: () =>
                        _water(() => actions.removeLastWater(logs.last)),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// "‹  Bugün / 22 Kasım 2026  ›" — gelecek günlere geçilemez.
class _DateSelector extends StatelessWidget {
  const _DateSelector({
    required this.date,
    required this.isToday,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime date;
  final bool isToday;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      radius: AppRadius.pill,
      child: Row(
        children: [
          IconButton(
            tooltip: 'Önceki gün',
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  isToday ? 'Bugün' : Fmt.longDate(date),
                  style: theme.titleMedium,
                ),
                if (isToday) Text(Fmt.longDate(date), style: theme.bodySmall),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Sonraki gün',
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

/// Kalori kartı + makro kartı + "Makro Ekle" + girişler listesi.
class _NutritionSection extends StatelessWidget {
  const _NutritionSection({
    required this.profile,
    required this.meals,
    required this.loading,
    required this.isToday,
    required this.onEditGoals,
    required this.onAdd,
    required this.onDismissed,
  });

  final UserProfile? profile;
  final List<Meal> meals;
  final bool loading;
  final bool isToday;
  final VoidCallback onEditGoals;
  final VoidCallback onAdd;
  final ValueChanged<Meal> onDismissed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final total = DailyNutrition.fromMeals(meals);
    final goal = profile?.dailyCalorieGoal ?? 0;
    final remaining = goal - total.calories;
    final ratio = goal > 0 ? total.calories / goal : 0.0;
    final over = goal > 0 && remaining < 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Kalori kartı
        AppCard(
          child: Stack(
            children: [
              Row(
                children: [
                  CircularProgressRing(
                    progress: ratio,
                    size: 150,
                    lineWidth: 12,
                    color: over ? AppColors.calorie : AppColors.primary,
                    center: loading
                        ? const SizedBox.square(
                            dimension: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                Fmt.integer(total.calories),
                                style: theme.headlineMedium?.copyWith(
                                  fontSize: 30,
                                ),
                              ),
                              Text('kcal', style: theme.bodyMedium),
                            ],
                          ),
                  ),
                  const SizedBox(width: AppSpacing.xl),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Hedef', style: theme.bodyMedium),
                        const SizedBox(height: 2),
                        Text(
                          goal > 0 ? '${Fmt.integer(goal)} kcal' : '—',
                          style: theme.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (goal > 0)
                          Text(
                            over
                                ? '${Fmt.integer(-remaining)} kcal fazla'
                                : '${Fmt.integer(remaining)} kcal kaldı',
                            style: theme.bodyMedium?.copyWith(
                              color: over
                                  ? AppColors.calorie
                                  : AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              Positioned(
                top: -8,
                right: -8,
                child: IconButton(
                  tooltip: 'Hedefleri düzenle',
                  onPressed: onEditGoals,
                  icon: const Icon(
                    Icons.edit_outlined,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        // Makro kartı
        AppCard(
          child: Column(
            children: [
              MacroProgressBar(
                label: 'Protein',
                current: total.proteinG,
                goal: profile?.proteinGoalG ?? 0,
                gradient: AppColors.proteinGradient,
              ),
              const SizedBox(height: AppSpacing.lg),
              MacroProgressBar(
                label: 'Karbonhidrat',
                current: total.carbG,
                goal: profile?.carbGoalG ?? 0,
                gradient: AppColors.carbGradient,
              ),
              const SizedBox(height: AppSpacing.lg),
              MacroProgressBar(
                label: 'Yağ',
                current: total.fatG,
                goal: profile?.fatGoalG ?? 0,
                gradient: AppColors.fatGradient,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(label: '+ Makro Ekle', onPressed: onAdd),
        const SizedBox(height: AppSpacing.xl),
        SectionHeader(title: isToday ? 'Bugünkü Girişler' : 'Girişler'),
        const SizedBox(height: AppSpacing.sm),
        if (!loading && meals.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Text(
              'Henüz giriş yok. "+ Makro Ekle" ile başla.',
              style: theme.bodyMedium,
            ),
          ),
        for (final m in meals.reversed) ...[
          Dismissible(
            key: ValueKey(m.id),
            direction: DismissDirection.endToStart,
            onDismissed: (_) => onDismissed(m),
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: AppSpacing.xl),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.error,
              ),
            ),
            child: _MealRow(meal: m),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

/// Küçük giriş satırı: saat, ad, "P 30g • K 50g • Y 10g", kalori.
class _MealRow extends StatelessWidget {
  const _MealRow({required this.meal});

  final Meal meal;

  static final _time = DateFormat('HH:mm', 'tr_TR');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    String g(double v) => '${Fmt.decimal(v)}g';
    return AppCard(
      radius: AppRadius.md,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      child: Row(
        children: [
          Text(
            _time.format(meal.eatenAt),
            style: theme.titleSmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meal.name,
                  style: theme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'P ${g(meal.proteinG)} • K ${g(meal.carbG)} • '
                  'Y ${g(meal.fatG)}',
                  style: theme.bodySmall,
                ),
              ],
            ),
          ),
          Text('${Fmt.integer(meal.calories)} kcal', style: theme.titleSmall),
        ],
      ),
    );
  }
}
